#!/usr/bin/env python3
"""Lays out Concourse D, levels 40 and 41, and its still props.

  python3 tools/floors/airport.py && scripts/generate --floor=airport

Downstairs is baggage claim; upstairs is one 40 m concourse, with check-in and security
at the head of the stairs. Scripts are in game/props/airport/. Pictures come from
tools/airport/art.py, sounds from tools/audio/airport.py.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

STEEL, VINYL, RUBBER, WALL = "airport_aluminum", "airport_vinyl", "airport_rubber", "airport_wall"
DARK, YELLOW, PANEL, TEAL = "#1c1d1f r0.5", "#f4b80c r0.5", "#cfcabb r0.55", "#24434a r0.45"
LOW, HIGH = 3.0, 3.5 # Ceilings.


# --- Props

def seats(rows):
    """Four linked chairs of black vinyl, or eight back to back."""
    parts, places = [], []
    for row in range(rows):
        turn = 1 if row == 0 else -1
        z0 = .30 if rows == 2 else 0
        def put(w, h, d, x, y, z, mat, tilt=None, r=None):
            parts.append(b(w, h, d, x * turn, y, (z + z0) * turn, mat, r=r, turn=[tilt * turn, 0, 0] if tilt else None))
        for i in range(4):
            x = (i - 1.5) * .6
            put(.52, .085, .49, x, .385, .04, VINYL, tilt=-3, r=.03)
            put(.52, .50, .065, x, .47, -.235, VINYL, tilt=-11, r=.028)
            put(.50, .012, .46, x, .374, .04, STEEL)
            places.append({"at": [rn(x * turn), .47, rn((.04 + z0) * turn)], "yaw": 0 if turn > 0 else 180, "size": [.54, .98, .56]})
        for i in range(5):
            x = (i - 2) * .6
            put(.045, .022, .36, x, .655, .02, "#0c0c0d r0.5", r=.01)
            put(.022, .28, .022, x, .37, .17, STEEL)
            put(.022, .28, .022, x, .37, -.13, STEEL)
        put(2.42, .05, .05, 0, .325, 0, STEEL)
    deep = .62 if rows == 1 else 1.22
    for x in (-.9, .9):
        parts += [b(.05, .325, .05, x, 0, 0, STEEL), b(.06, .025, deep * .92, x, 0, 0, STEEL, r=.01)]
        if rows == 2:
            parts.append(b(.05, .05, .6, x, .325, 0, STEEL))
    parts += [hit(2.44, .46, deep, 0, 0, 0 if rows == 2 else .02)]
    return prop(parts, seats=places)


def counter(long, front=PANEL, deep=.62, high=1.05):
    """A desk to stand at, on +Z."""
    out = [b(long, high - .13, deep - .12, 0, .09, 0, front), b(long - .04, .09, deep - .2, 0, 0, 0, DARK), b(long + .06, .04, deep, 0, high - .04, 0, "#3b3f42 r0.35", r=.012),
           b(long, .05, .012, 0, high - .2, deep / 2 - .058, YELLOW)]
    n = max(1, round(long / 1.2))
    for i in range(1, n):
        out.append(b(.008, high - .3, .006, -long / 2 + i * long / n, .1, deep / 2 - .058, "#8f8b7e"))
    return out + [hit(long, high, deep, 0, 0, 0)]


def shelving():
    """Tagged boxes nobody has come for."""
    import random
    random.seed(41)
    out = []
    for x in (-1.5, -.5, .5, 1.5):
        for z in (-.2, .2):
            out.append(b(.04, 2.3, .04, x, 0, z, STEEL))
    for y in (.12, .68, 1.24, 1.8):
        out.append(b(3.06, .03, .46, 0, y, 0, STEEL))
        x = -1.42
        while x < 1.2:
            w, h = random.uniform(.26, .46), random.uniform(.18, .4)
            tone = random.choice(["#a9835a r0.9", "#9c7850 r0.9", "#b39063 r0.9", "#6d7a80 r0.7"])
            out += [b(w, h, .36, x + w / 2, y + .03, random.uniform(-.02, .02), tone), b(.08, .05, .004, x + w / 2, y + .03 + h * .5, .205, "#efeadb r0.8")]
            x += w + random.uniform(.03, .16)
    return prop(out + [hit(3.06, 2.3, .46, 0, 0, 0)])


def board():
    """The case that holds the flaps, and its feet."""
    w = 6.25
    return prop([b(w, 2.56, .2, 0, .62, 0, "#121315 r0.5", r=.02), b(w + .1, .06, .26, 0, 3.17, 0, STEEL), b(w + .1, .06, .26, 0, .58, 0, STEEL), b(w - .1, .006, .006, 0, 2.80, .102, "#77736a"),
                 b(w - .1, .006, .006, 0, .885, .102, "#77736a"),
                 *[q for x in (-2.5, 2.5) for q in (b(.14, .6, .14, x, 0, 0, STEEL), b(.3, .03, .7, x, 0, 0, STEEL))],
                 hit(w, 2.6, .24, 0, .58, 0), hit(5.3, .6, .2, 0, 0, 0)], script="airport/airport_board")


def ghost():
    """Where carousel 2 was: a paler track in the floor and its bolts, cut off flush."""
    out = []
    r = 1.55
    for side in (-1, 1):
        out.append(b(1.05, .002, 5.9, side * r, 0, 2.95, "#c2beb2 r0.5"))
        out += [b(.012, .003, 5.9, side * r + e * .525, 0, 2.95, "#6d6a62 r0.7") for e in (-1, 1)]
        out += [cyl(.035, .004, side * r + e * .46, 0, .5 + i * 1.05, "#57544e r0.5 m0.5") for i in range(6) for e in (-1, 1)]
    ring = arc(0, 0, r + .525, 0, 180, 24) + arc(0, 0, r - .525, 180, 0, 24)
    out.append(prism([[p[0], p[1]] for p in ring], .002, 0, 0, 5.9, "#c2beb2 r0.5", turn=[90, 0, 0]))
    out[-1]["at"] = [0, rn(-(r + .525) / 2 + .001), rn(5.9 + (r + .525) / 2)]
    return prop(out)


def bin_():
    return prop([lathe([[.2, 0], [.2, .82], [.215, .84], [.215, .9], [.2, .92]], 0, 0, 0, STEEL), cyl(.38, .02, 0, .9, 0, DARK), b(.34, .22, .02, 0, .63, .195, DARK), hit(.42, .92, .42, 0, 0, 0)],
                script="waste_bin")


def props():
    chair = [b(.46, .06, .44, 0, .42, 0, "#6d4a32 r0.6", r=.02), b(.46, .42, .04, 0, .52, -.21, "#6d4a32 r0.6", r=.015, turn=[-8, 0, 0])] + [b(.03, .42, .03, x, 0, z, "#8b6a45 r0.5") for x in (-.2, .2) for z in (-.19, .19)]
    crew_chair = [b(.46, .05, .44, 0, .43, 0, "#7b4a3a r0.8", r=.02), b(.44, .3, .04, 0, .62, -.21, "#7b4a3a r0.8", r=.015, turn=[-8, 0, 0])] + [b(.025, .92 if z < 0 else .43, .025, x, 0, z, STEEL) for x in (-.21, .21) for z in (-.21, .19)]
    circle = [[.80 * math.cos(math.tau * i / 40), .80 * math.sin(math.tau * i / 40)] for i in range(40)]
    P_ = {
        "airport_hub": prop([], script="airport/airport"),
        "airport_seats": seats(1),
        "airport_seats_double": seats(2),
        "airport_company": prop([], script="airport/airport_company"),
        "airport_column": prop([lathe([[.34, 0], [.34, .12], [.3, .14], [.3, HIGH - .16], [.36, HIGH - .14], [.36, HIGH]], 0, 0, 0, PANEL, sides=28), lathe([[.342, 0], [.342, .13]], 0, 0, 0, STEEL, sides=28), hit(.6, HIGH, .6, 0, 0, 0)]),
        "airport_column_low": prop([lathe([[.34, 0], [.34, .12], [.3, .14], [.3, LOW - .16], [.36, LOW - .14], [.36, LOW]], 0, 0, 0, PANEL, sides=28), lathe([[.342, 0], [.342, .13]], 0, 0, 0, STEEL, sides=28), hit(.6, LOW, .6, 0, 0, 0)]),
        "airport_board": board(),
        "airport_info": prop([b(.62, .98, .34, 0, .06, 0, PANEL, r=.01), b(.56, .06, .28, 0, 0, 0, DARK), b(.7, .04, .42, 0, 1.03, 0, "#3b3f42 r0.35", r=.012), b(.62, .06, .01, 0, .86, .172, YELLOW), hit(.7, 1.06, .42, 0, 0, 0)], script="airport/airport_info"),
        "airport_walkway": prop([], script="airport/airport_walkway"),
        "airport_carousel": prop([], script="airport/airport_carousel"),
        "airport_ghost_carousel": ghost(),
        "airport_bridge": prop([], script="airport/airport_bridge"),
        "airport_gate_bay": prop([], script="airport/airport_gate_bay"),
        "airport_gate_desk": prop([b(.95, 1.0, .5, 0, .05, -.02, PANEL, r=.015), b(.88, .05, .42, 0, 0, -.02, DARK), b(1.02, .035, .58, 0, 1.04, 0, "#3b3f42 r0.35", r=.012), b(.96, .07, .01, 0, .84, -.275, YELLOW), hit(1.0, 1.08, .56, 0, 0, 0)], script="airport/airport_gate_desk"),
        "airport_checkin": prop([b(1.0, .92, .5, -.5, .09, 0, PANEL), b(.96, .09, .42, -.5, 0, 0, DARK), b(1.06, .04, .62, -.5, 1.01, 0, "#3b3f42 r0.35", r=.012),
                                                 b(.16, 1.01, .5, .52, 0, -.02, PANEL), b(.36, .04, .5, .62, 1.01, 0, "#3b3f42 r0.35", r=.012), b(.7, .04, .3, .85, 1.01, .1, "#3b3f42 r0.35", r=.012),
                                                 b(.8, .07, .95, .95, 0, .75, STEEL, r=.01), b(.7, .006, .85, .95, .07, .75, RUBBER),
                                                 b(1.0, .05, .012, -.5, .85, .252, YELLOW), hit(1.06, 1.05, .62, -.5, 0, 0), hit(1.0, 1.05, .4, .75, 0, .0)], script="airport/airport_checkin"),
        "airport_counter": prop(counter(3.2)),
        "airport_xray": prop([], script="airport/airport_xray"),
        "airport_detector": prop([], script="airport/airport_detector"),
        "airport_phone": prop([], script="airport/airport_phone"),
        "airport_phone_hood": prop([b(.03, .75, .42, -.32, 0, .21, STEEL, r=.008), b(.03, .75, .42, .32, 0, .21, STEEL, r=.008), b(.67, .03, .42, 0, .74, .21, STEEL, r=.008), b(.64, .035, .3, 0, -.02, .16, "#3b3f42 r0.35", r=.01), b(.3, .02, .2, 0, .72, .22, "airport_tube")]),
        "airport_scope": prop([], script="airport/airport_scope"),
        "airport_smoking": prop([], script="airport/airport_smoking"),
        "airport_ashtray": prop([lathe([[.15, 0], [.15, .02], [.03, .05], [.025, .55], [.12, .58], [.135, .63], [.12, .63], [.105, .6], [0, .6]], 0, 0, 0, STEEL), cyl(.2, .004, 0, .606, 0, "#8f8b80 r1"), hit(.26, .63, .26, 0, 0, 0)], script="airport/airport_ashtray"),
        "airport_smoking_bench": prop([b(1.9, .1, .5, 0, .36, .03, "#7a5a2c r0.55", r=.03), b(1.9, .42, .08, 0, .5, -.2, "#7a5a2c r0.55", r=.03, turn=[-9, 0, 0]), b(1.8, .05, .06, 0, .31, 0, STEEL)] + [b(.05, .32, .4, x, 0, 0, STEEL) for x in (-.8, .8)] + [hit(1.9, .46, .56, 0, 0, 0)],
                                      seats=[{"at": [x, .47, .04], "size": [.58, .95, .56]} for x in (-.62, 0, .62)]),
        "airport_vending": prop([*[b(w, h, d, x, y, z, TEAL) for w, h, d, x, y, z in ((1.0, .9, .62, 0, .06, 0), (1.0, .33, .62, 0, 1.68, 0), (.05, .74, .62, -.475, .95, 0), (.22, .74, .62, .39, .95, 0), (.74, .74, .05, -.09, .95, -.28))],
                                 b(.92, .06, .54, 0, 0, 0, DARK), b(.72, .72, .01, -.09, .96, -.25, "#dfe3dc r0.6"), b(.73, .73, .006, -.09, .955, .30, "glass"),
                                 b(.76, .02, .02, -.09, 1.67, .31, STEEL), b(.76, .02, .02, -.09, .945, .31, STEEL), b(.02, .74, .02, -.46, .945, .31, STEEL), b(.02, .74, .02, .285, .945, .31, STEEL),
                                 b(.66, .02, .04, -.09, 1.655, .26, "airport_tube"), b(.98, .2, .02, 0, 1.70, .31, "#1b2f34 r0.5"), b(.58, .26, .03, -.1, .39, .305, STEEL, r=.01), b(.5, .18, .02, -.1, .43, .315, DARK), hit(1.0, 2.0, .64, 0, 0, 0)], script="airport/airport_vending"),
        "airport_locker": prop([b(.02, 1.8, .45, x, 0, 0, TEAL, solid=True) for x in (-.19, .19)] + [b(.4, 1.8, .02, 0, 0, -.22, TEAL), b(.4, .02, .45, 0, 1.8, 0, TEAL), b(.4, .08, .45, 0, 0, 0, DARK), b(.36, .02, .4, 0, 1.45, 0, TEAL), b(.3, .015, .015, 0, 1.38, 0, STEEL),
                                b(.07, .52, .26, 0, .82, 0, "#24344f r0.95", r=.03), b(.075, .015, .262, 0, .9, 0, "#f4b80c r0.6"), lathe([[0, .01], [.09, .01], [.13, .005], [.13, -.005], [.11, .0], [.09, .06], [.0, .07]], 0, 1.475, .02, "#24344f r0.9"), hit(.4, 1.82, .45, 0, 0, 0)], script="hinged"),
        "airport_hatch": prop([b(1.0, .06, .06, 0, .72, .03, STEEL), b(.06, .72, .06, -.47, 0, .03, STEEL), b(.06, .72, .06, .47, 0, .03, STEEL), b(.88, .72, .01, 0, 0, .01, "#0a0b0c r0.9")] + [b(.085, .68, .008, -.40 + i * .089, .04, .03 + .006 * (i % 2), RUBBER) for i in range(10)]),
        "airport_fountain": prop([q for x, y in ((-.27, .98), (.27, .82)) for q in (b(.46, .2, .42, x, y - .2, .22, STEEL, r=.05), b(.36, .012, .3, x, y - .006, .23, "#5d5f5e r0.35 m0.5", r=.005), cyl(.02, .035, x + .1, y, .24, STEEL), b(.34, y - .22, .2, x, .02, .1, STEEL), b(.06, .03, .012, x, y - .1, .432, DARK))]
                                 + [b(1.1, 1.0, .03, 0, .5, .015, STEEL), hit(1.0, 1.0, .42, 0, 0, .21)], script="airport/airport_fountain"),
        "airport_clocks": prop([b(3.3, .92, .03, 0, -.44, .015, "#dcd6c6 r0.5"), b(3.36, .03, .05, 0, .48, .02, STEEL), b(3.36, .03, .05, 0, -.46, .02, STEEL)], script="airport/airport_clocks"),
        "airport_mailboxes": prop([], script="airport/airport_mailboxes"),
        "airport_mail_table": prop([b(1.6, .04, .42, 0, .86, .21, "#b9a888 r0.6", r=.01), b(1.54, .86, .36, 0, 0, .19, "#a4937a r0.6"), b(.012, .8, .004, 0, .04, .372, "#6f624e"), hit(1.6, .9, .42, 0, 0, .21)]),
        "airport_tape": prop([], script="airport/airport_tape"),
        "airport_crew_table": prop([cyl(.95, .035, 0, .72, 0, "#cbbf9f r0.4", solid=False), cyl(.08, .7, 0, .02, 0, STEEL), cyl(.5, .025, 0, 0, 0, STEEL), hit(.7, .74, .7, 0, 0, 0)]),
        "airport_crew_chair": prop(crew_chair + [hit(.44, .45, .44, 0, 0, 0)], seats=[{"at": [0, .48, .02], "size": [.5, .95, .5]}]),
        "airport_quiet": prop([], script="airport/airport_quiet"),
        "airport_quiet_chair": prop(chair + [hit(.46, .46, .46, 0, 0, 0)], seats=[{"at": [0, .48, .02], "size": [.52, .95, .52]}]),
        "airport_book_stand": prop([b(.36, .03, .3, 0, .78, 0, "#8b6a45 r0.5", r=.008), b(.06, .78, .06, 0, 0, 0, "#8b6a45 r0.5"), b(.3, .03, .26, 0, 0, 0, "#8b6a45 r0.5", r=.01), hit(.34, .8, .28, 0, 0, 0)]),
        "airport_lost": prop(counter(2.6), script="airport/airport_lost"),
        "airport_shelves": shelving(),
        "airport_sign": prop([], script="airport/airport_sign"),
        "airport_poster": prop([], script="airport/airport_poster"),
        "airport_meeting": prop([prism(circle, .003, 0, 0, 0, YELLOW, turn=[90, 0, 0]), prism([[p[0] * .84, p[1] * .84] for p in circle], .003, 0, .0005, 0, "#8f8c83 r0.5", turn=[90, 0, 0])], script="airport/airport_meeting"),
        "airport_bin": bin_(),
        "airport_portal": prop([b(.16, 2.75, .14, x, 0, .07, STEEL, r=.01) for x in (-1.9, 1.9)] + [b(3.96, .16, .14, 0, 2.72, .07, STEEL, r=.01), b(3.64, 2.72, .03, 0, 0, .03, "#c4bca6 r0.6"), b(.01, 2.72, .034, 0, 0, .03, "#8d8778"), b(3.64, .1, .04, 0, 0, .035, RUBBER)]),
        "airport_rope": prop([q for x in (-.9, .9) for q in (cyl(.3, .025, x, 0, 0, STEEL), cyl(.05, .94, x, .02, 0, STEEL), cyl(.07, .05, x, .93, 0, DARK))] + [b(1.8, .05, .004, 0, .88, 0, "#24434a r0.8"), hit(1.86, .95, .06, 0, 0, 0)]),
        "airport_smoking_glass": prop([b(3.7, 2.2, .02, 0, 0, 0, "glass"), *[b(.05, 2.2, .09, x, 0, 0, STEEL) for x in (-1.83, -.61, .61, 1.83)], b(3.7, .05, .09, 0, 2.16, 0, STEEL), b(3.7, .05, .09, 0, 0, 0, STEEL), b(3.7, .1, .006, 0, 1.2, .013, "#f4b80c r0.5"), hit(3.7, 2.2, .1, 0, 0, 0)]),
    }
    disc = P_["airport_meeting"]["boxes"]
    for q in disc:  # A prism lying down turns about its middle.
        q["at"][1] = rn(q["at"][1] - q["size"][1] / 2 + .0015)
        q["at"][2] = 0
    wprops("airport", P_)


# --- Plan

def floor():
    core0 = [wall("core_west", [-3, -3], [-3, 1.3], WALL), wall("core_east", [3, -3], [3, 1.3], WALL), wall("core_north", [-3, -3], [3, -3], WALL)]
    wells = [well("stairwell", [-15.3, -11.0, -12.7, -4.55], 0, 1, WALL)]
    flights = [stairs("stairs", -14, -4.4, 0, 2.4, 4.0, 6.6, RUBBER, rail=STEEL, panel="glass")]
    rails = on(1, rail("rail_west", [-15.25, -11.0], [-15.25, -4.6], STEEL, panel="glass"), rail("rail_east", [-12.75, -11.0], [-12.75, -4.6], STEEL, panel="glass"), rail("rail_south", [-15.25, -4.6], [-12.75, -4.6], STEEL, panel="glass"))

    # Storey 0: baggage claim.
    rooms = [room("claim", [-20, 1.3, 20, 13.6], "airport_terrazzo", "airport_ceiling", LOW), room("claim_stairs", [-20, -15, -8, 1.3], "airport_terrazzo", "airport_ceiling", LOW)]
    walls = [
        wall("claim_north", [-20, 1.3], [20, 1.3], WALL, [gap("to_stairs", 6.2, 9.4, 2.6), gap("elevator", 20, 1.2, 2.2)], height=LOW),
        wall("claim_south", [-20, 13.6], [20, 13.6], WALL, height=LOW), wall("claim_west", [-20, 1.3], [-20, 13.6], WALL, height=LOW), wall("claim_east", [20, 1.3], [20, 13.6], WALL, height=LOW),
        wall("claim_stairs_west", [-20, -15], [-20, 1.3], WALL, height=LOW), wall("claim_stairs_north", [-20, -15], [-8, -15], WALL, height=LOW), wall("claim_stairs_east", [-8, -15], [-8, 1.3], WALL, height=LOW)]
    p = [
        P("hub", "airport_hub", 0, 0),
        P("carousel_1", "airport_carousel", 0, 13.5, 180, number=1),
        P("carousel_2", "airport_ghost_carousel", -6.6, 13.5, 180),
        P("carousel_3", "airport_carousel", -13.2, 13.5, 180, number=3, endless=True, bags=["box"]),
        P("claim_sign_1", "airport_sign", 0, 4.2, 180, y=2.55, front="claim_1", back="claim_1", hanging=True, rods=.28),
        P("claim_sign_3", "airport_sign", -13.2, 4.2, 180, y=2.55, front="claim_3", back="claim_3", hanging=True, rods=.28),
        P("claim_to_depart", "airport_sign", -13.8, 1.42, 0, y=2.8, front="depart_up", glow=.9),
        P("claim_exits", "airport_sign", 0, 1.42, 0, y=2.62, front="exits"),
        P("claim_ground", "airport_sign", 6.7, 6.6, 90, y=2.55, front="ground", back="exits", hanging=True, rods=.28),
        P("claim_meeting_sign", "airport_sign", 9.6, 5.0, 180, y=2.55, front="meeting", back="meeting", hanging=True, rods=.28),
        P("claim_meeting", "airport_meeting", 9.6, 5.0),
        P("seats_claim", "airport_seats_double", 6.9, 9.6, 90, rep=(3, 1, 2.7, 0)),
        P("seats_claim_wall", "airport_seats", -6.6, 1.95, 0),
        P("seats_claim_west", "airport_seats", -19.3, 7.6, 90),
        P("claim_column_a", "airport_column_low", 4.4, 4.0), P("claim_column_b", "airport_column_low", 13.2, 4.0), P("claim_column_c", "airport_column_low", -9.9, 3.6), P("claim_column_d", "airport_column_low", -17.4, 3.6),
        P("claim_poster_a", "airport_poster", -19.9, 4.4, 90, y=1.55, picture="mezzanine"),
        P("claim_poster_b", "airport_poster", -19.9, 10.8, 90, y=1.55, picture="tuesday"),
        P("claim_poster_c", "airport_poster", 6.2, 13.5, 180, y=1.55, picture="concourse_e"),
        P("claim_poster_d", "airport_poster", 11.6, 13.5, 180, y=1.55, picture="warm"),
        P("claim_notice", "document", -3.6, 1.42, 0, y=1.55, text="airport/claim", standing=True, fixed=True),
        P("claim_phone", "airport_phone", 5.6, 1.4, 0, y=1.35, paged=True, lines=["phone_4", "phone_1", "phone_5"]),
        P("claim_phones_sign", "airport_sign", 5.6, 1.4, 0, y=2.05, front="phones", glow=.8),
        P("claim_bin", "airport_bin", 7.2, 1.75), P("claim_bin_west", "airport_bin", -8.9, 1.75),
        # Lost and Found, at the east end.
        P("lost_counter", "airport_lost", 16.2, 6.0, -90),
        P("lost_counter_more", "airport_counter", 16.2, 8.9, -90),
        P("lost_shelves", "airport_shelves", 19.6, 5.2, -90), P("lost_shelves_more", "airport_shelves", 19.6, 9.6, -90),
        P("lost_sign", "airport_sign", 16.0, 7.6, -90, y=2.55, front="lost", hanging=True, rods=.28),
        P("lost_ledger", "document", 16.1, 8.3, -90, y=1.055, text="airport/ledger"),
        P("lost_poster", "airport_poster", 19.9, 12.2, -90, y=1.55, picture="ordinary"),
        # Around the stairs.
        P("stairs_sign", "airport_sign", -14.0, -3.9, 0, y=2.62, front="depart_up", back="claim_down", hanging=True, rods=.2),
        P("stairs_ground", "airport_sign", -8.12, -6.0, -90, y=2.2, front="ground", glow=.8),
        P("seats_stairs", "airport_seats", -8.65, -6.0, -90), P("seats_stairs_b", "airport_seats", -8.65, -9.2, -90),
        P("seats_stairs_west", "airport_seats", -19.3, -8.4, 90),
        P("stairs_poster", "airport_poster", -19.9, -4.4, 90, y=1.55, picture="unattended"),
        P("stairs_poster_b", "airport_poster", -14, -14.9, 0, y=1.55, picture="ordinary"),
        P("stairs_phone", "airport_phone", -8.1, -2.4, -90, y=1.35, paged=True, lines=["phone_6", "phone_2"]),
        P("stairs_bin", "airport_bin", -8.4, -11.6, -90),
    ]
    lights = [
        Lt("claim_cove", -17.4, 4.4, LOW - .02, (3.4, .22), .6, 7.5, "#fff1da", "airport_cove", (6, 1, 7, 0)),
        Lt("claim_tube", -13.2, 9.6, LOW - .02, (.25, 3.4), .75, 8, "#eaf4ee", "airport_tube", (1, 1, 1, 1)),
        Lt("claim_tube_1", -2.6, 9.4, LOW - .02, (.25, 3.4), .75, 8, "#eaf4ee", "airport_tube", (2, 1, 5.2, 0)),
        Lt("claim_tube_east", 8.4, 9.4, LOW - .02, (.25, 3.4), .6, 8, "#eaf4ee", "airport_tube", (2, 1, 5.0, 0)),
        Lt("lost_light", 18.0, 7.4, LOW - .02, (.25, 2.6), .6, 6, "#ffe9c4", "airport_cove"),
        Lt("stairs_cove", -10.3, -9.6, LOW - .02, (.22, 3.0), .6, 7, "#fff1da", "airport_cove", (1, 2, 1, 7)),
        Lt("stairs_cove_west", -17.7, -8.0, LOW - .02, (.22, 3.0), .5, 7, "#fff1da", "airport_cove"),
    ]

    walls += [wall("claim_core_west", [-3, -3], [-3, 1.3], WALL, height=LOW), wall("claim_core_east", [3, -3], [3, 1.3], WALL, height=LOW), wall("claim_core_north", [-3, -3], [3, -3], WALL, height=LOW)]

    # Storey 1: departures.
    quiet, smoke, crew, bridge = [3.4, -3.3, 6.4, 1.3], [6.8, -3.1, 12.2, 1.3], [12.6, -5.2, 17.1, 1.3], [17.5, -14.5, 20, 1.3]
    rooms += on(1, room("concourse", [-20, 1.3, 20, 8.3], "airport_terrazzo", "airport_ceiling", HIGH), room("gates", [-20, 8.3, 20, 15], "airport_carpet", "airport_ceiling", HIGH),
                room("checkin", [-20, -15, -8, 1.3], "airport_terrazzo", "airport_ceiling", HIGH), room("quiet", quiet, "airport_carpet", "airport_ceiling", 2.9),
                room("smoking", smoke, "airport_terrazzo", "airport_ceiling", 3.0), room("crew", crew, "airport_carpet", "airport_ceiling", 2.9), room("bridge", bridge, "airport_bridge_floor", "airport_bridge", 2.45))
    walls += on(1, *core0,
        wall("up_north", [-20, 1.3], [20, 1.3], WALL, [gap("to_checkin", 6.2, 9.4, 2.9), gap("elevator", 20, 1.2, 2.2), gap("quiet_way", 24.9, .95, 2.1), gap("smoking_way", 27.55, 1.0, 2.2), gap("smoking_front", 30.15, 3.7, 2.2), gap("crew_way", 34.0, .95, 2.1), gap("bridge_way", 38.75, 1.05, 2.1)], height=HIGH),
        wall("up_south", [-20, 15], [20, 15], WALL, windows=(3.5, .48, .4, 2.75), height=HIGH), wall("up_west", [-20, 1.3], [-20, 15], WALL, height=HIGH), wall("up_east", [20, 1.3], [20, 15], WALL, height=HIGH),
        wall("checkin_west", [-20, -15], [-20, 1.3], WALL, height=HIGH), wall("checkin_north", [-20, -15], [-8, -15], WALL, height=HIGH), wall("checkin_east", [-8, -15], [-8, 1.3], WALL, height=HIGH),
        wall("security_west", [-17.6, -2.0], [-12.68, -2.0], WALL, height=1.15, thickness=.12), wall("security_east", [-9.7, -2.0], [-8, -2.0], WALL, height=1.15, thickness=.12),
        wall("quiet_west", [3.4, -3.3], [3.4, 1.3], "#7d8f8a r0.95", height=2.9), wall("quiet_east", [6.4, -3.3], [6.4, 1.3], "#7d8f8a r0.95", height=2.9), wall("quiet_north", [3.4, -3.3], [6.4, -3.3], "#7d8f8a r0.95", height=2.9),
        wall("smoking_west", [6.8, -3.1], [6.8, 1.3], "#c2ab7a r0.7", height=3.0), wall("smoking_east", [12.2, -3.1], [12.2, 1.3], "#c2ab7a r0.7", height=3.0), wall("smoking_north", [6.8, -3.1], [12.2, -3.1], "#c2ab7a r0.7", height=3.0),
        wall("crew_west", [12.6, -5.2], [12.6, 1.3], WALL, height=2.9), wall("crew_east", [17.1, -5.2], [17.1, 1.3], WALL, height=2.9), wall("crew_north", [12.6, -5.2], [17.1, -5.2], WALL, height=2.9),
        wall("bridge_west", [17.5, -14.5], [17.5, 1.3], "airport_bridge", height=2.45), wall("bridge_east", [20, -14.5], [20, 1.3], "airport_bridge", height=2.45),
        wall("bridge_north", [17.5, -14.5], [20, -14.5], "airport_bridge", [gap("other_way", 1.25, 1.05, 2.1)], height=2.45))
    up = [
        P("board", "airport_board", 0, 9.0, 180),
        P("info", "airport_info", 2.7, 7.0, 180),
        P("walkway_west_back", "airport_walkway", -11.2, 4.3, 180, length=11), P("walkway_west_on", "airport_walkway", -11.2, 5.75, 0, length=11),
        P("walkway_east_back", "airport_walkway", 11.2, 4.3, 180, length=11), P("walkway_east_on", "airport_walkway", 11.2, 5.75, 0, length=11),
        P("company", "airport_company", 0, 8.6),
        P("columns_west", "airport_column", -18.6, 8.3, rep=(3, 1, 7.0, 0)), P("columns_east", "airport_column", 4.6, 8.3, rep=(3, 1, 7.0, 0)),
        P("seats_a", "airport_seats_double", -17.4, 10.3, rep=(5, 1, 2.62, 0)), P("seats_b", "airport_seats_double", 6.9, 10.3, rep=(5, 1, 2.62, 0)),
        P("seats_c", "airport_seats_double", -12.0, 12.6), P("seats_d", "airport_seats_double", 14.6, 12.6, rep=(2, 1, 2.62, 0)),
        P("seats_window", "airport_seats", 0, 13.4, 0, rep=(1, 1, 1, 0)),
        # Gates.
        P("bay_d1", "airport_gate_bay", -16, 14.06, 180), P("bay_d2", "airport_gate_bay", -8, 14.06, 180), P("bay_d3", "airport_gate_bay", 8.6, 14.06, 180),
        P("sign_d1", "airport_sign", -16, 13.2, 180, y=2.98, front="gate_d1"), P("sign_d2", "airport_sign", -8, 13.2, 180, y=2.98, front="gate_d2"), P("sign_d3", "airport_sign", 8.6, 13.2, 180, y=2.98, front="gate_d3"),
        P("sign_d4", "airport_sign", 18.75, 1.4, 0, y=2.62, front="gate_d4"),
        P("desk_d1", "airport_gate_desk", -18.6, 13.2, 180, gate="D1"), P("desk_d2", "airport_gate_desk", -5.4, 13.2, 180, gate="D2"), P("desk_d3", "airport_gate_desk", 11.2, 13.2, 180, gate="D3"),
        P("desk_d4", "airport_gate_desk", 17.2, 1.75, 0, gate="D4", reader=True),
        P("bridge", "airport_bridge", 18.75, -6.6),
        # Signs that disagree.
        P("over_west", "airport_sign", -4.9, 5.0, 90, y=2.75, front="gates_west", back="rest_west", hanging=True, rods=.56),
        P("over_east", "airport_sign", 4.9, 5.0, -90, y=2.75, front="gates_east", back="rest_east", hanging=True, rods=.56),
        P("over_far_west", "airport_sign", -17.5, 5.0, 90, y=2.75, front="connecting", back="gates_east", hanging=True, rods=.56),
        P("over_far_east", "airport_sign", 17.4, 5.0, -90, y=2.75, front="connecting", back="gates_west", hanging=True, rods=.56),
        P("end_sign", "airport_sign", -19.9, 5.0, 90, y=3.1, front="concourses"), P("portal", "airport_portal", -19.9, 5.0, 90),
        P("clocks", "airport_clocks", 19.9, 5.0, -90, y=2.0),
        P("bin_c", "airport_bin", -4.2, 1.75),
        P("bin_d", "airport_bin", 12.4, 1.75), P("bin_gates", "airport_bin", 4.6, 13.9, 180),
        # Along the north wall.
        P("fountain", "airport_fountain", -7.9, 1.4), P("vending", "airport_vending", -6.4, 1.72),
        P("phone_up", "airport_phone", -5.1, 1.4, 0, y=1.35, paged=True, lines=["phone_1", "phone_3", "phone_2", "phone_5"]),
        P("quiet_sign", "airport_sign", 4.9, 1.4, 0, y=2.32, front="quiet", glow=.6), P("smoking_sign", "airport_sign", 9.5, 1.4, 0, y=2.48, front="smoking", glow=.8), P("crew_sign", "airport_sign", 14.0, 1.4, 0, y=2.32, front="crew", glow=.6),
        P("poster_a", "airport_poster", 2.0, 1.4, 0, y=1.55, height=1.3, picture="tuesday"), P("poster_b", "airport_poster", -2.0, 1.4, 0, y=1.55, height=1.3, picture="mezzanine"),
        P("poster_c", "airport_poster", 15.6, 1.4, 0, y=1.55, height=1.3, picture="warm"),
        P("poster_west", "airport_poster", -19.9, 11.6, 90, y=1.6, picture="concourse_e"), P("poster_east", "airport_poster", 19.9, 10.6, -90, y=1.6, picture="ordinary"),
        P("scope", "airport_scope", 13.6, 14.35, 180),
        # Behind the board: payphones.
        P("pay_phones", "airport_phone", -1.5, 9.12, 0, y=1.32, rep=(3, 1, .8, 0), pay=True), P("pay_hoods", "airport_phone_hood", -1.5, 9.12, 0, y=1.02, rep=(3, 1, .8, 0)),
        P("pay_sign", "airport_sign", -.7, 9.11, 0, y=2.1, front="phones", glow=.8), P("board_poster", "airport_poster", 1.75, 9.1, 0, y=1.75, height=1.5, picture="ordinary"),
        # The quiet room, seats two.
        P("quiet_room", "airport_quiet", 4.9, -1.0, size=[2.8, 2.9, 4.4]), P("quiet_chair_a", "airport_quiet_chair", 4.58, -.9, 180), P("quiet_chair_b", "airport_quiet_chair", 5.22, -.9, 180),
        P("quiet_stand", "airport_book_stand", 5.95, .6, 180), P("quiet_book", "document", 5.95, .6, 180, y=.815, text="airport/visitors"),
        # The smoking lounge.
        P("smoking_air", "airport_smoking", 9.5, -.9, size=[5.2, 3.0, 4.2]), P("smoking_glass", "airport_smoking_glass", 10.15, 1.3),
        P("smoking_bench_a", "airport_smoking_bench", 8.0, -2.6), P("smoking_bench_b", "airport_smoking_bench", 11.7, -.9, -90), P("ashtray_lit", "airport_ashtray", 9.35, -2.4, lit=True), P("ashtray_b", "airport_ashtray", 11.6, -2.5), P("ashtray_c", "airport_ashtray", 11.7, .45),
        # The crew room.
        P("crew_table_mail", "airport_mail_table", 14.9, -5.08), P("crew_mail", "airport_mailboxes", 14.9, -5.05, y=.92), P("crew_tape", "airport_tape", 12.92, -2.6, 90, y=.9), P("crew_tape_table", "airport_mail_table", 12.72, -2.6, 90),
        P("crew_table", "airport_crew_table", 15.6, -1.8), P("crew_chair_a", "airport_crew_chair", 15.6, -.95, 180), P("crew_chair_b", "airport_crew_chair", 15.6, -2.7, 0), P("crew_chair_c", "airport_crew_chair", 16.45, -1.8, -90),
        P("crew_lockers", "airport_locker", 12.88, -4.9, 90, rep=(1, 4, 0, .41), door=[.38, 1.7, .02], at=[0, .94, .235], material=TEAL, title="the locker"), P("crew_poster", "airport_poster", 17.0, .2, -90, y=1.55, height=1.2, picture="mezzanine"),
        P("crew_roster", "document", 16.98, -3.8, -90, y=1.55, text="airport/roster", standing=True, fixed=True),
        # Check-in and security.
        P("checkin_desk", "airport_checkin", -13.6, -14.2), P("checkin_more", "airport_counter", -17.2, -14.2), P("checkin_more_east", "airport_counter", -10.2, -14.2),
        P("checkin_hatch", "airport_hatch", -12.65, -14.93),
        P("checkin_sign", "airport_sign", -14, -14.88, 0, y=2.55, front="checkin"),
        P("checkin_scale_poster", "airport_poster", -19.9, -8.0, 90, y=1.6, picture="unattended"),
        P("security_sign", "airport_sign", -11.4, -3.7, 180, y=2.75, front="security", back="claim_down", hanging=True, rods=.56),
        P("detector", "airport_detector", -11.95, -2.0), P("xray", "airport_xray", -10.35, -2.1, -90),
        P("ropes", "airport_rope", -11.45, -7.6, 90), P("ropes_b", "airport_rope", -11.45, -5.5, 90),
        P("carry_on_rules", "document", -8.12, -5.6, -90, y=1.6, text="airport/carry_on", standing=True, fixed=True),
        P("seats_checkin", "airport_seats", -19.3, -5.4, 90), P("seats_checkin_b", "airport_seats", -8.65, -9.6, -90),
        P("phone_checkin", "airport_phone", -8.1, .1, -90, y=1.35, paged=True, lines=["phone_2", "phone_6"]),
    ]
    p += on(1, *up)
    lights += on(1,
        Lt("walk_cove", -17.4, 5.02, HIGH - .02, (4.2, .3), .42, 8, "#ffeed2", "airport_cove", (8, 1, 4.97, 0)),
        Lt("gate_pool", -17.0, 11.6, HIGH - .02, (1.2, 1.2), .62, 6.5, "#ffe2b4", "airport_cove", (2, 1, 8.6, 0)),
        Lt("gate_pool_east", 9.6, 11.6, HIGH - .02, (1.2, 1.2), .62, 6.5, "#ffe2b4", "airport_cove", (2, 1, 7.4, 0)),
        Lt("board_light", 0, 7.2, HIGH - .02, (5.0, .12), .5, 5.5, "#fff1da", "airport_cove"),
        Lt("checkin_cove", -17.2, -12.9, HIGH - .02, (3.4, .25), .5, 7, "#fff1da", "airport_cove", (2, 1, 6.6, 0)),
        Lt("security_tube", -10.9, -2.8, HIGH - .02, (.25, 2.6), .6, 7, "#eaf4ee", "airport_tube"), Lt("checkin_side", -17.8, -5.6, HIGH - .02, (.25, 2.6), .36, 7, "#fff1da", "airport_cove"),
        Lt("smoking_light", 9.5, -.8, 2.98, (1.8, .3), .5, 5, "#f0d089", "airport_cove"), Lt("crew_light", 14.9, -2.2, 2.88, (.3, 1.6), .6, 5.5, "#eaf4ee", "airport_tube"),
        Lt("quiet_light", 4.9, .4, 2.88, (.3, .3), .16, 4, "#ffdcae", "airport_cove"))
    # The bridge's lamps are in pairs about its middle, so both ends match.
    lights += on(1, Lt("bridge_light", 18.75, -12.18, 2.3, (.1, .1), .36, 5, "#e6f2ea", panel=False, rep=(1, 4, 0, 3.72)))
    p.append({"id": "liminal_balloon", "kind": "liminal_balloon", "at": [0, 0], "set": {"spots": [[-19.3, 14.3, 1], [19.3, 8.8, 1], [-8.7, -14.3, 1], [19.3, 2, 0], [-19.3, -14.3, 0]]}})
    wfloor("airport", HIGH, rooms, walls, p, lights, "airport_rubber", wells=wells, stairs=flights, rails=rails)
    stop(40, "Baggage Claim", "airport")
    stop(41, "Concourse D", "airport", 1)
    views([
        {"name": "airport_board", "level": 41, "at": [0, 1.67, 2.2], "yaw": 180, "pitch": 3},
        {"name": "airport_long_view", "level": 41, "at": [-19, 1.67, 7.4], "yaw": -84, "pitch": -3},
        {"name": "airport_gates", "level": 41, "at": [-19.3, 1.67, 12.0], "yaw": -100, "pitch": -4},
        {"name": "airport_carousel", "level": 40, "at": [-3.6, 1.67, 3.2], "yaw": 205, "pitch": -9},
        {"name": "airport_claim", "level": 40, "at": [-16, 1.67, 4.0], "yaw": -104, "pitch": -4},
        {"name": "airport_security", "level": 41, "at": [-13.8, 1.67, -3.6], "yaw": 235, "pitch": -8},
    ], "airport_")


if __name__ == "__main__":
    props()
    floor()
