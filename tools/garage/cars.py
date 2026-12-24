#!/usr/bin/env python3
"""Builds the garage's cars as art/models/garage_cars/<model>.glb and data/garage/models.json.

  tools/garage/cars.py [MODEL ...]

Needs numpy and scipy. All makes are invented.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from car import *
from mesh import write_glb


def coupe():
    """Halcyon Meridian GT, 1971. A fastback, and the one on the turntable."""
    c = Car("coupe", length=4.82, half=[(-2.41, .90), (-1.4, .955), (-.3, .92), (.6, .915), (1.5, .94), (2.41, .87)],
            low=[(-2.41, .36), (-1.9, .24), (0, .2), (1.9, .22), (2.41, .3)],
            shoulder=[(-2.41, .88), (-1.75, .955), (-1.2, .985), (-.55, .93), (.7, .915), (1.5, .90), (2.41, .80)],
            deck=[(-2.41, .905), (-1.7, .95), (.8, .945), (1.4, .955), (2.0, .90), (2.41, .815)],
            side=[(0, .13), (.05, .085), (.2, .045), (.5, .005), (.62, 0), (.68, .012), (.9, .05), (.96, .075), (1, .115)],
            wheels=[-1.36, 1.42], radius=.34, arch=.38, cowl=.83, rear_deck=-1.78, rake=(.16, .20), nose_round=(.3, .10), tail_round=(.25, .07),
            fender=.62, cuts=[.36, -.62], arch_trim=False,
            cabin=dict(windshield=[.80, .08], backlight=[-1.74, -.80], height=1.325, edge=1.245, roof_half=[(-1.0, .59), (-.2, .645), (.3, .62)], bow=.13,
                       sides=[(0, .045, "black"), (.045, .58, "glass"), (.58, 1, "body")], inset=.085, rear_width=.80, droop=(.05, .02), seat="#1d1b1a", trim="#171616", buckets=True,
                       seat_lift=.13, seat_tall=.56, rear_seat=-.98, dash_back=.42, lining="#3a3632", carpet="#141313", inside_back=-1.45, wheel_x=.37))
    c.shell(); c.cabin()
    spec = c.inside()
    b = c.body
    c.line_up(.62); c.line_up(-.52)
    c.deck_line(2.18, .9); c.deck_seam(.86, 2.18, .80); c.deck_line(-1.98, .8); c.deck_seam(-2.38, -1.98, .8)
    white = mat("#ffffff", .34, .1, slot="second")
    for x in (-.30, .14): c.stripe(.95, 2.39, x, x + .16, white)
    b.box((.52, .07, .62), (0, .975, 1.38), PAINT, .03) # Scoop.
    b.box((.44, .04, .02), (0, .982, 1.69), BLACK, .004)
    c.line_along(-2.2, 2.25, [(-2.2, .32), (0, .27), (2.25, .31)], BLACK, .05, .004)
    c.grille(1.62, .19, .67, bars=5, posts=0, frame=.02, out=.0)
    for x in (.70, .53): c.lamp(x, .67, .072, out=.03)
    c.plate((.1, .1, .02), (0, .67, .025), mat("#a01814", .4), .004) # Badge.
    c.bumper(True, .475, .10, .08, .05, .35, half=.86)
    c.plate((.16, .055, .02), (.62, .385, -.005), AMBER, .004)
    c.plate((1.62, .15, .02), (0, .74, .005), BLACK, .004, front=False)
    for x in (.70, .53, .36): c.plate((.135, .105, .03), (x, .74, .01), RED, .008, front=False)
    c.plate((.07, .06, .03), (.2, .74, .008), WHITE, .006, front=False)
    c.bumper(False, .53, .10, .08, .05, .35, half=.88)
    c.plate((1.5, .02, .1), (0, .945, .02), PAINT, .008, front=False) # Lip.
    c.handles(-.36, y=.80); c.mirrors(.50); c.exhaust(-.5, .5)
    spec.update(plates=[[0, .40, 2.455], [0, .40, -2.44]], lamps=[[.62, .67, 2.44], [.55, .74, -2.44]], engine=1.45, hood=.96)
    return c, spec, wheel(.34, .23, "mag", .62), steering(.185, 3, wood=True)


def fins():
    """Corvane Regent, 1960. Long, two colors, and proud of its fins."""
    c = Car("fins", length=5.56, half=[(-2.78, .93), (-1.4, .985), (.4, .98), (1.6, .985), (2.78, .92)],
            low=[(-2.78, .36), (-2.0, .24), (0, .2), (2.0, .24), (2.78, .34)],
            shoulder=[(-2.78, 1.12), (-2.2, 1.10), (-1.2, 1.0), (-.3, .94), (1.0, .93), (2.78, .90)],
            deck=[(-2.78, .84), (-2.0, .93), (-1.3, .965), (.9, .975), (1.8, .985), (2.4, .955), (2.78, .88)],
            side=[(0, .12), (.05, .07), (.25, .015), (.45, 0), (.52, .02), (.58, .045), (.75, .03), (.92, .025), (.97, .04), (1, .07)],
            tone_at=5, wheels=[-1.42, 1.62], radius=.36, arch=.40, arch_flat=.92, cowl=1.0, rear_deck=-1.52, rake=(-.12, .02), nose_round=(.25, .12), tail_round=(.12, .03),
            fender=.70, two_tone_roof=True,
            cabin=dict(windshield=[.97, .30], backlight=[-1.47, -1.02], height=1.47, edge=1.385, roof_half=[(-1.2, .66), (0, .70), (.5, .68)], bow=.24,
                       sides=[(0, .03, "chrome"), (.03, .50, "glass"), (.50, .535, "chrome"), (.535, .90, "glass"), (.90, 1, "roof")], inset=.10, rear_width=.86, seat="#7e9a93", trim="#c9c2ad", lining="#cfc8b4",
                       carpet="#37413f", rear_seat=-1.02, dash_back=.50, seat_lift=.26, wheel_x=.42, wheel_tilt=.36))
    c.shell(); c.cabin()
    spec = c.inside()
    for z in (.72, -.32, -1.18): c.line_up(z, y0=None if z > -1 else .78)
    c.deck_line(2.56, .9); c.deck_seam(1.03, 2.56, .80); c.deck_line(-1.62, .72); c.deck_seam(-2.74, -1.62, .72)
    mid = [(-2.74, .74), (-1, .66), (2.7, .66)]
    c.line_along(-2.74, 2.72, mid, CHROME, .035, .014)
    c.line_along(-2.74, 2.4, [(-2.74, .95), (-1.4, .83), (2.4, .79)], CHROME, .022, .010)
    c.line_along(-1.0, 1.15, .27, CHROME, .05, .008)
    c.grille(1.24, .20, .60, bars=4, posts=22, frame=.028)
    for x in (.74, .57): c.lamp(x, .77, .078, out=.03)
    c.plate((1.0, .02, .02), (0, .80, .01), CHROME, .006)
    c.stripe(1.1, 2.5, -.012, .012, CHROME, .012)
    c.bumper(True, .44, .17, .12, .07, .6, guards=(.42,))
    c.bumper(False, .47, .17, .12, .07, .6, guards=(.42,))
    c.grille_back = None
    for y in (.62, .67, .72): c.plate((1.15, .012, .02), (0, y, .006), CHROME, .004, front=False)
    for y in (.80, .93): c.lamp(.80, y, .058, front=False, m=RED, out=.03)
    c.lamp(.80, .67, .05, front=False, m=WHITE, out=.02)
    for f in (1, -1): # Chrome along the fins.
        zs = np.linspace(-2.78, -1.2, 12)
        c.body.tube([[f * (c.section(z)[0][-1, 0] - .005), float(c.shoulder(z)) + .004, z] for z in zs], .012, CHROME, sides=5)
    c.handles(.30 - .5, -1.05, y=.86); c.mirrors(.68, both=False); c.exhaust(-.55)
    c.body.tube([[-.8, .93, 1.6], [-.8, 1.9, 1.52]], .003, STEEL, sides=4)
    spec.update(plates=[[0, .47, 2.93], [0, .47, -2.93]], lamps=[[.66, .77, 2.83], [.80, .86, -2.8]], engine=1.7, hood=.98)
    return c, spec, wheel(.36, .18, "cap", .60, white=.62), steering(.215, 2, "#cfc8b4")


def boxy(name="boxy", taxi=False):
    """Marlow Fleetmaster, 1976: square, long and everywhere. The taxi and the Baronet are the same car."""
    c = Car(name, length=5.62, half=[(-2.81, .95), (-1.5, .985), (.5, .985), (1.7, .985), (2.81, .95)],
            low=[(-2.81, .38), (-2.0, .26), (0, .22), (2.0, .26), (2.81, .36)],
            shoulder=[(-2.81, .93), (-1.4, .96), (.2, .945), (1.0, .94), (2.81, .91)],
            deck=[(-2.81, .93), (-1.6, .985), (.9, .98), (1.8, .985), (2.6, .955), (2.81, .93)],
            side=[(0, .10), (.05, .055), (.3, .02), (.60, 0), (.64, .012), (.92, .028), (.97, .04), (1, .065)],
            wheels=[-1.50, 1.55], radius=.355, arch=.395, arch_flat=.90, cowl=.92, rear_deck=-1.74, rake=(.03, -.03), nose_round=(.10, .035), tail_round=(.10, .035),
            fender=.80, two_tone_roof=True,
            cabin=dict(windshield=[.89, .22], backlight=[-1.70, -1.22], height=1.45, edge=1.375, roof_half=[(-1.4, .64), (0, .67), (.5, .65)], bow=.10,
                       sides=[(0, .035, "black"), (.035, .445, "glass"), (.445, .49, "body" if taxi else "chrome"), (.49, .80, "glass"), (.80, 1, "roof")], inset=.085, rear_width=.84,
                       seat="#1c1c1e" if taxi else "#5b1d22", trim="#26221f" if taxi else "#451a1c", rear_seat=-1.20, dash_back=.46, seat_lift=.25, wheel_x=.42, lining="#a9a08c"))
    c.shell(); c.cabin()
    spec = c.inside()
    for z in (.70, -.42, -1.30): c.line_up(z, y0=None if z > -1 else .82)
    c.deck_line(2.66, .92); c.deck_seam(.95, 2.66, .84); c.deck_line(-1.80, .82); c.deck_seam(-2.78, -1.80, .82)
    c.line_along(-2.74, 2.74, .52, CHROME if not taxi else RUBBER, .05, .016)
    c.line_along(-1.05, 1.12, .27, CHROME, .04, .008)
    c.stripe(1.0, 2.6, -.30, -.29, PAINT, .010); c.stripe(1.0, 2.6, .29, .30, PAINT, .010)
    c.grille(.92, .26, .74, bars=1, posts=18, frame=.03, out=.02)
    for x in (.80, .61): c.plate((.17, .13, .03), (x, .76, .01), CLEAR, .01)
    c.plate((.40, .17, .02), (.705, .76, .002), CHROME, .01)
    c.plate((.40, .05, .025), (.705, .64, .005), AMBER, .008)
    c.bumper(True, .45, .17, .12, .08, .45, guards=(.34,), strip=True)
    c.bumper(False, .47, .17, .12, .08, .45, guards=(.34,), strip=True)
    c.plate((.13, .26, .03), (.85, .75, .006), RED, .012, front=False)
    c.plate((.15, .28, .012), (.85, .75, .0), CHROME, .006, front=False)
    c.plate((.10, .09, .03), (.70, .67, .004), WHITE, .008, front=False)
    c.plate((1.15, .012, .015), (0, .84, .006), CHROME, .004, front=False)
    c.handles(-.26, -1.15, y=.84); c.mirrors(.58); c.exhaust(-.55)
    if taxi:
        c.body.box((.62, .16, .20), (0, 1.54, -.30), mat("#efe6c8", .4, 0, DOME), .03)
        c.body.box((.68, .03, .24), (0, 1.455, -.30), BLACK, .008)
        check = [mat("#101010", .5), mat("#e9e4d2", .5)]
        n = 44
        for i in range(n):
            z0, z1 = -2.0 + 3.6 * i / n, -2.0 + 3.6 * (i + 1) / n
            for row in (0, 1): c.panel_side(z0, z1, .63 + .035 * row, .665 + .035 * row, check[(i + row) % 2], .0035, 2)
    else:
        c.body.tube([[0, 1.0, 2.70], [0, 1.045, 2.71]], .006, CHROME, sides=5) # Hood ornament.
        c.body.lathe([[-.006, .02], [.006, .02], [.007, .014], [.007, 0]], (0, 1.055, 2.71), CHROME, "z", 14)
    spec.update(plates=[[0, .47, 2.97], [0, .62, -2.83]], lamps=[[.70, .76, 2.84], [.85, .75, -2.84]], engine=1.7, hood=.985)
    return c, spec, wheel(.355, .20, "dog" if taxi else "cap", .60, white=0 if taxi else .3, color="#15171a" if taxi else None), steering(.20, 2, "#141414" if taxi else "#3c1618")


def wagon():
    """Corvane Homestead, 1972. Room for everybody, and wood that isn't."""
    c = Car("wagon", length=5.50, half=[(-2.75, .93), (-1.5, .985), (.5, .98), (1.7, .985), (2.75, .92)],
            low=[(-2.75, .36), (-2.0, .25), (0, .21), (2.0, .25), (2.75, .34)],
            shoulder=[(-2.75, .96), (-1.4, .975), (.2, .945), (1.0, .935), (2.75, .88)],
            deck=[(-2.75, .96), (.9, .975), (1.8, .98), (2.45, .94), (2.75, .885)],
            side=[(0, .12), (.05, .07), (.3, .015), (.58, 0), (.64, .012), (.92, .032), (.97, .05), (1, .075)],
            wheels=[-1.48, 1.55], radius=.355, arch=.40, cowl=.95, rear_deck=-2.60, rake=(.05, .06), nose_round=(.2, .08), tail_round=(.12, .04), fender=.72,
            cabin=dict(windshield=[.92, .22], backlight=[-2.66, -2.34], height=1.53, edge=1.455, roof_half=[(-2.4, .66), (0, .70), (.5, .67)], bow=.10, droop=(.03, .04),
                       sides=[(0, .03, "black"), (.03, .325, "glass"), (.325, .35, "body"), (.35, .60, "glass"), (.60, .635, "body"), (.635, .955, "glass"), (.955, 1, "body")], inset=.085, rear_width=.93,
                       seat="#7a5a34", trim="#4a3524", rear_seat=-.95, cargo=[-2.5, -1.3], inside_back=-2.55, dash_back=.47, seat_lift=.26, wheel_x=.42, lining="#b8ab90"))
    c.shell(); c.cabin()
    spec = c.inside()
    for z in (.72, -.38, -1.22): c.line_up(z, y0=None if z > -1 else .82)
    c.deck_line(2.55, .9); c.deck_seam(.98, 2.55, .82)
    wood = mat("#6b4322", .55); pale = mat("#b98f55", .5)
    for z0, z1 in ((-2.70, -1.89), (-1.07, 1.14), (1.96, 2.62)): c.panel_side(z0, z1, .40, .80, wood, .003, 14)
    c.panel_side(-1.92, -1.04, .775, .80, wood, .003, 8); c.panel_side(1.11, 1.99, .775, .80, wood, .003, 8)
    for y in (.47, .55, .63, .70):
        for z0, z1 in ((-2.70, -1.91), (-1.05, 1.12), (1.98, 2.62)): c.panel_side(z0, z1, y, y + .006, mat("#4a2d15", .6), .0036, 14)
    c.line_along(-2.72, 2.64, .805, pale, .03, .012); c.line_along(-1.05, 1.12, .395, pale, .03, .012)
    c.line_along(-2.72, -1.92, .395, pale, .03, .012); c.line_along(1.98, 2.64, .395, pale, .03, .012)
    c.grille(1.0, .19, .68, bars=7, posts=2, frame=.022)
    for x in (.76, .59): c.lamp(x, .69, .078, out=.03)
    c.bumper(True, .45, .15, .10, .06, .45); c.bumper(False, .43, .15, .10, .06, .45)
    c.plate((.20, .05, .02), (.55, .54, .0), AMBER, .006)
    c.plate((.11, .24, .03), (.83, .70, .006), RED, .012, front=False)
    c.plate((1.35, .22, .008), (0, .70, .003), wood, .002, front=False)
    c.plate((.12, .03, .03), (0, .88, .01), CHROME, .008, front=False)
    for f in (1, -1): # Roof rack.
        c.body.tube([[f * .52, 1.535, -2.0], [f * .52, 1.59, -1.95], [f * .52, 1.59, -.75], [f * .52, 1.535, -.7]], .013, CHROME)
    for z in (-1.75, -1.35, -.95): c.body.tube([[-.52, 1.585, z], [.52, 1.585, z]], .010, CHROME)
    c.handles(-.24, -1.10, y=.87); c.mirrors(.60); c.exhaust(-.6)
    spec.update(plates=[[0, .47, 2.90], [0, .56, -2.77]], lamps=[[.67, .69, 2.80], [.83, .70, -2.77]], engine=1.7, hood=.98)
    return c, spec, wheel(.355, .19, "cap", .60), steering(.20, 2, "#3a2a1c")


def pickup():
    """Tolliver Half-Ton, 1966."""
    c = Car("pickup", length=5.05, half=[(-2.52, .955), (0, .965), (2.0, .965), (2.52, .94)],
            low=[(-2.52, .42), (-1, .36), (1, .36), (2.52, .42)],
            shoulder=[(-2.52, 1.17), (0, 1.17), (1.2, 1.13), (2.52, 1.08)],
            deck=[(-2.52, .74), (.9, 1.19), (1.6, 1.18), (2.3, 1.12), (2.52, 1.06)],
            side=[(0, .06), (.05, .03), (.45, .0), (.56, 0), (.60, .03), (.66, .035), (.90, .03), (.97, .045), (1, .08)],
            wheels=[-1.42, 1.50], radius=.38, arch=.43, cowl=.92, rear_deck=-.66, rake=(0, .02), nose_round=(.14, .05), tail_round=(.04, .01), fender=.70, bed=True, chrome=True,
            tone_at=None,
            cabin=dict(windshield=[.89, .46], backlight=[-.62, -.54], height=1.83, edge=1.745, roof_half=[(-.55, .69), (.5, .69)], bow=.12, droop=(.03, .03),
                       sides=[(0, .05, "body"), (.05, .24, "glass"), (.24, .255, "chrome"), (.255, .86, "glass"), (.86, 1, "body")], inset=.085, rear_width=.93,
                       seat="#33403a", trim="#2c3430", dash_back=.36, seat_lift=.36, seat_tall=.50, raised=.13, wheel_x=.42, wheel_tilt=.62, lining="#9aa39b", inside_back=-.60))
    c.shell(); c.cabin()
    spec = c.inside()
    # The bed.
    b = c.body
    deep = .74
    for f in (1, -1):
        b.box((.05, 1.155 - deep, 1.78), (f * .86, (1.155 + deep) / 2, -1.61), PAINT)
        b.box((.12, .03, 1.82), (f * .90, 1.165, -1.60), PAINT, .01)
        b.box((.20, .26, .86), (f * .74, deep + .13, -1.42), PAINT, .05)
    b.box((1.72, .03, 1.82), (0, deep, -1.60), mat("#3d3f3c", .8, .3))
    for i in range(9): b.box((.05, .012, 1.80), (-.64 + .16 * i, deep + .02, -1.60), mat("#55574f", .75, .3))
    b.box((1.72, .44, .05), (0, .955, -.70), PAINT); b.box((1.84, .43, .05), (0, .95, -2.51), PAINT, .012)
    b.box((1.5, .012, .06), (0, 1.17, -2.51), CHROME, .004)
    c.plate((1.0, .16, .012), (0, .93, .003), SECOND, .004, front=False)
    c.line_up(.66); c.line_up(-.36); c.line_up(-.68, m=GAP, wide=.03)
    c.deck_line(2.42, .9); c.deck_seam(.95, 2.42, .80)
    c.line_along(-2.45, 2.40, .815, CHROME, .025, .010)
    c.grille(1.46, .26, .80, bars=3, posts=9, m=mat("#d9d7cc", .4), back=BLACK, frame=.03)
    for x in (.70,): c.lamp(x, .80, .10, out=.035)
    c.plate((.13, .05, .02), (.70, .62, .0), AMBER, .006)
    c.bumper(True, .50, .15, .08, .07, .25, m=mat("#d9d7cc", .4)); c.bumper(False, .48, .15, .08, .07, .10, m=mat("#d9d7cc", .4))
    c.plate((.09, .20, .03), (.87, .82, .006), RED, .012, front=False)
    c.handles(-.22, y=1.03); c.mirrors(.62)
    c.exhaust(-.6, y=.33)
    spec.update(plates=[[0, .50, 2.66], [0, .62, -2.545]], lamps=[[.70, .80, 2.57], [.87, .82, -2.55]], engine=1.6, hood=1.18)
    return c, spec, wheel(.38, .19, "dog", .58, color="#d9d7cc"), steering(.215, 2, "#23282a")


def van():
    """Tolliver Carryall, 1974. Somebody lived in one."""
    c = Car("van", length=4.75, half=[(-2.37, .955), (0, .985), (1.8, .98), (2.37, .90)],
            low=[(-2.37, .38), (-1.5, .32), (1.5, .32), (2.37, .40)],
            shoulder=[(-2.37, 1.18), (1.2, 1.18), (2.37, 1.14)],
            deck=[(-2.37, 1.18), (1.9, 1.17), (2.2, 1.13), (2.37, 1.06)],
            side=[(0, .07), (.05, .035), (.45, .005), (.56, 0), (.62, .008), (.9, .022), (.97, .03), (1, .04)], tone_at=5,
            wheels=[-1.35, 1.35], radius=.35, arch=.40, cowl=1.88, rear_deck=-2.30, rake=(0, .12), nose_round=(.35, .10), tail_round=(.10, .03), fender=.6,
            cabin=dict(windshield=[1.86, 1.34], backlight=[-2.32, -2.27], height=1.98, edge=1.86, roof_half=[(-2.3, .86), (.6, .87), (1.4, .80)], bow=.20, droop=(.02, .05),
                       sides=[(0, .035, "body"), (.035, .245, "glass"), (.245, .275, "body"), (.275, .30, "body"), (.30, .52, "glass"), (.52, .56, "body"), (.56, 1, "body")], inset=.02, rear_width=.99,
                       seat="#8a5a2a", trim="#3b2c20", carpet="#241a14", raised=.14, seat_lift=.34, buckets=True, dash_back=.40, wheel_x=.46, wheel_tilt=.75, inside_back=-2.28, lining="#c98f4a", dash_up=-.02))
    c.shell(); c.cabin()
    spec = c.inside()
    c.line_up(1.38, y0=.62); c.line_up(.42); c.line_up(-.30); c.line_up(.36)
    c.line_along(-2.3, 2.15, .79, CHROME, .025, .010)
    c.line_along(-1.6, -.30, 1.02, BLACK, .03, .010) # The sliding door's rail.
    for y0, col in ((.92, "#d8782a"), (.97, "#e0a53a"), (1.02, "#7d3b1c")): c.panel_side(-2.28, 1.95, [(-2.28, y0 - .1), (0, y0), (1.95, y0 - .07)], [(-2.28, y0 - .055), (0, y0 + .045), (1.95, y0 - .025)], mat(col, .4), .003, 30)
    c.grille(1.05, .15, .78, bars=4, frame=.022, m=mat("#d9d7cc", .4))
    c.lamp(.68, .78, .09, out=.035)
    c.plate((.14, .05, .02), (.66, .64, .0), AMBER, .006)
    c.bumper(True, .47, .15, .09, .06, .35); c.bumper(False, .47, .15, .09, .06, .30)
    c.plate((.09, .22, .03), (.86, .85, .006), RED, .012, front=False)
    b = c.body # Bunk and curtain.
    b.box((1.5, .10, 1.1), (0, .80, -1.65), mat("#6b7d52", .95), .04); b.box((1.5, .30, 1.1), (0, .60, -1.65), mat("#6b4322", .7))
    b.box((.5, .12, .3), (.4, .90, -2.0), mat("#d8d0ba", .95), .05)
    c.body.grid([[[x, y, -2.16 + .02 * np.sin(x * 40)] for y in (1.16, 1.84)] for x in np.linspace(-.74, .74, 60)], mat("#a85a2c", .95))
    c.handles(.56, y=.98); c.mirrors(1.30); c.exhaust(-.6, y=.3)
    spec.update(plates=[[0, .47, 2.52], [0, .62, -2.40]], lamps=[[.68, .78, 2.42], [.86, .85, -2.40]], engine=1.9, hood=1.15)
    return c, spec, wheel(.35, .19, "dog", .60, color="#cfcbbd"), steering(.21, 2, "#2a211a")


def pico():
    """Vellini Pico, 1973. Imported, tiny, and a joy."""
    c = Car("pico", length=3.36, half=[(-1.68, .70), (-1.0, .745), (.3, .745), (1.1, .74), (1.68, .67)],
            low=[(-1.68, .30), (-1.2, .23), (0, .20), (1.2, .23), (1.68, .29)],
            shoulder=[(-1.68, .84), (0, .865), (1.0, .85), (1.68, .76)],
            deck=[(-1.68, .86), (.7, .90), (1.2, .865), (1.55, .79), (1.68, .72)],
            side=[(0, .10), (.05, .06), (.3, .01), (.55, 0), (.62, .015), (.9, .045), (.96, .06), (1, .085)],
            wheels=[-1.06, 1.10], radius=.265, arch=.30, cowl=.70, rear_deck=-1.62, rake=(.10, .10), nose_round=(.35, .10), tail_round=(.30, .08), fender=.6, arch_trim=False,
            cabin=dict(windshield=[.68, .22], backlight=[-1.64, -1.20], height=1.36, edge=1.285, roof_half=[(-1.2, .50), (0, .545), (.4, .52)], bow=.10, droop=(.05, .02),
                       sides=[(0, .035, "black"), (.035, .56, "glass"), (.56, .60, "body"), (.60, .88, "glass"), (.88, 1, "body")], inset=.075, rear_width=.86,
                       seat="#a8702c", trim="#1d1a18", rear_seat=-.98, dash_back=.32, seat_lift=.20, seat_tall=.46, buckets=True, wheel_x=.32, wheel_tilt=.55, lining="#cfc4a6", inside_back=-1.5))
    c.shell(); c.cabin()
    spec = c.inside()
    c.line_up(.50); c.line_up(-.42); c.deck_line(1.50, .85); c.deck_seam(.74, 1.50, .80)
    c.line_along(-1.55, 1.55, .52, CHROME, .018, .008)
    c.grille(.72, .13, .56, bars=6, frame=.016)
    c.lamp(.52, .58, .082, out=.04)
    c.lamp(.27, .40, .055, out=.10, m=mat("#d8b23a", .1, .3, HEAD)) # Fog lamps.
    c.bumper(True, .37, .075, .07, .05, .3, half=.70); c.bumper(False, .40, .075, .07, .05, .3, half=.70)
    c.plate((.09, .15, .03), (.56, .60, .0), RED, .012, front=False)
    c.plate((.30, .012, .02), (0, .80, .012), CHROME, .004, front=False)
    c.handles(-.28, y=.74); c.mirrors(.46); c.exhaust(-.35, y=.2)
    for i, x in enumerate((-.5, .5)): c.body.tube([[x * .8, .70, -1.68], [x * .8, .70, -1.86]], .008, CHROME) # Luggage rack.
    spec.update(plates=[[0, .37, 1.80], [0, .50, -1.72]], lamps=[[.52, .58, 1.74], [.56, .60, -1.70]], engine=1.15, hood=.89)
    return c, spec, wheel(.265, .145, "dog", .62, color="#c9ccd0"), steering(.18, 3, "#141414")


MODELS = {"coupe": coupe, "fins": fins, "boxy": boxy, "taxi": lambda: boxy("taxi", True), "wagon": wagon, "pickup": pickup, "van": van, "pico": pico}


def write(models, wanted=()):
    """Builds the models, or those that are wanted. tools/diner/cars.py uses this too."""
    out = ROOT / "data/garage/models.json"
    known = json.loads(out.read_text()) if out.exists() else {}
    for name, build in models.items():
        if wanted and name not in wanted: continue
        car, spec, wheels, wheel_node = build()
        write_glb(ROOT / f"art/models/garage_cars/{name}.glb", {"Body": car.body, "Glass": car.glass, "Wheel": wheels, "Steering": wheel_node})
        k = car.k
        track = [float(car.x_at(z, k["radius"])) - k.get("tuck", 0.12) for z in k["wheels"]]
        spec.update(length=k["length"], half=float(max(car.half(np.linspace(car.back, car.front, 40)))), height=spec["roof"], radius=k["radius"],
                    wheels=[[t, z] for t, z in zip(track, k["wheels"])], shoulder=float(car.shoulder(0.0)))
        known[name] = json.loads(json.dumps(spec, default=float), parse_float=lambda s: round(float(s), 4))
        print(name, car.body.count(), car.glass.count(), wheels.count(), wheel_node.count(), "triangles")
    out.parent.mkdir(exist_ok=True)
    out.write_text("{\n" + ",\n".join(f'  "{n}": {json.dumps(s)}' for n, s in sorted(known.items())) + "\n}\n")


if __name__ == "__main__":
    write(MODELS, sys.argv[1:])
