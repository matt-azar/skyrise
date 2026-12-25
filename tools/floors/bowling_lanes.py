#!/usr/bin/env python3
"""Writes data/props/bowling_lanes.json: lanes, ball return, racks and score sheets.

A lane's origin is on the ground at the foul line, and its pins are at -Z.
Run scripts/generate afterwards.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

TEAL, TANGERINE, CREAM = "#1d6b6e r0.4", "#d4622a r0.4", "#efe2c6 r0.5"
MUSTARD, CHARCOAL, BRASS = "#d9a030 r0.45", "#23211f r0.6", "#b08a3c r0.28 m1"
STEEL, DARK = "#8d9194 r0.35 m1", "#121214 r0.9"

TOP, HALF, GUTTER, DEPTH = 0.015, 0.527, 0.235, 0.075
EDGE, SIDE = HALF + GUTTER, 0.875
MASK_Z, MASK_LOW, MASK_HIGH = -17.93, 0.62, 2.2


def channel(way):
    """A gutter: a long half-round trough. The outline is cut out and drawn out along the lane."""
    middle = (HALF + EDGE) / 2 * way
    r = GUTTER / 2
    arc_points = [[r * math.cos(a), DEPTH - DEPTH * math.sin(a) + 0.012] for a in [math.pi * i / 10 for i in range(11)]]
    outline = arc_points + [[-r, 0], [r, 0]]
    return prism(outline, 19.2, middle, TOP - DEPTH - 0.012, -9.6, "#3b3e41 r0.32 m0.3")


def lane():
    parts = [
        # What people walk on and bump into.
        hit(1.75, 0.1, 22.2, 0, TOP - 0.1, -6.8),
        hit(1.75, 2.2, 2.97, 0, 0, -19.415),
        b(1.75, 0.03, 4.3, 0, TOP - 0.03, 2.15, "bowling_lane"),
        b(2 * HALF, 0.11, 19.2, 0, TOP - 0.11, -9.6, "bowling_lane"),
        b(1.75, 0.032, 0.02, 0, TOP - 0.031, 4.305, BRASS),
        channel(1), channel(-1),
    ]
    for way in (1, -1):
        parts += [
            b(SIDE - EDGE, 0.11, 17.9, (EDGE + SIDE) / 2 * way, TOP - 0.098, -8.95, TEAL),
            b(0.006, 0.004, 17.9, (EDGE + 0.012) * way, TOP + 0.012, -8.95, BRASS),
            # The walls beside the pins.
            b(SIDE - EDGE - 0.005, 1.0, 2.17, (EDGE + SIDE) / 2 * way, -0.12, -19.02, "#b9ae98 r0.55"),
        ]
    parts += [
        # The pit, and the panel that carries the mural.
        b(1.75, 0.02, 0.9, 0, -0.14, -19.65, DARK),
        b(1.75, 1.3, 0.03, 0, -0.14, -20.115, DARK),
        b(1.75, MASK_HIGH - MASK_LOW, 0.05, 0, MASK_LOW, MASK_Z - 0.03, CHARCOAL),
        b(1.75, 0.035, 0.03, 0, MASK_LOW - 0.005, MASK_Z + 0.008, BRASS),
        b(1.75, 0.03, 0.03, 0, MASK_HIGH - 0.03, MASK_Z + 0.008, BRASS),
        b(1.75, 0.02, 1.4, 0, MASK_HIGH - 0.02, -18.65, CHARCOAL),
        b(1.75, 0.02, 1.1, 0, 1.45, -18.6, DARK),
    ] + machine()
    return prop(parts, script="bowling/lane", merge=True)


def machine():
    """The still parts of the pinsetter's back, seen from the corridor behind. It faces -Z."""
    parts = [
        b(1.66, 1.35, 0.02, 0, 0, -20.16, "#2c3234 r0.5 m0.4"),
        b(1.66, 0.03, 0.7, 0, 0, -20.53, "#3a3c3e r0.6 m0.5"),
    ]
    for x in (0.845, -0.845):
        parts += [b(0.05, 2.12, 0.05, x, 0, z, TEAL) for z in (-20.2, -20.87)]
        parts += [b(0.05, 0.05, 0.72, x, y, -20.535, TEAL) for y in (0.06, 1.3, 2.07)]
    parts += [b(1.69, 0.05, 0.04, 0, y, z, TEAL) for y, z in ((2.07, -20.2), (2.07, -20.87), (0.06, -20.87))]
    # Name plate across the top.
    parts += [b(1.62, 0.2, 0.02, 0, 1.86, -20.875, CREAM, r=0.009), b(1.62, 0.012, 0.024, 0, 1.845, -20.875, TANGERINE)]
    # Motor with cooling ribs on a bracket, its pulley and the gearbox it drives.
    parts += [
        b(0.42, 0.03, 0.34, 0.6, 0.14, -20.5, CHARCOAL),
        cyl(0.25, 0.3, 0.63, 0.145, -20.5, "#4f6b5c r0.45", turn=[90, 0, 0]),
        cyl(0.17, 0.05, 0.63, 0.27, -20.665, CHARCOAL, turn=[90, 0, 0]),
        b(0.12, 0.08, 0.14, 0.63, 0.41, -20.47, "#4f6b5c r0.45", r=0.01),
        b(0.3, 0.3, 0.24, 0.62, 0.72, -20.42, "#5a5d60 r0.5 m0.6", r=0.03),
        cyl(0.05, 0.24, 0.62, 0.75, -20.6, STEEL, turn=[90, 0, 0]),
        tube([(0.6, 0.46, -20.4), (0.6, 0.6, -20.36), (0.72, 0.68, -20.34), (0.75, 1.3, -20.3), (0.4, 1.38, -20.28)], 0.012, "#1a1a1a r0.6"),
    ]
    parts += [cyl(0.27, 0.008, 0.63, 0.266, -20.38 - 0.035 * i, "#46604f r0.45", turn=[90, 0, 0]) for i in range(7)]
    # The axle that carries the wheel, and the chute that takes pins forward from its top.
    parts += [
        b(0.09, 0.09, 0.5, -0.2, 0.71, -20.4, CHARCOAL),
        b(0.07, 0.75, 0.05, -0.2, 0.0, -20.24, CHARCOAL),
        b(0.5, 0.012, 0.62, -0.2, 1.44, -20.5, STEEL, turn=[14, 0, 0]),
        b(0.012, 0.1, 0.62, 0.055, 1.45, -20.5, STEEL, turn=[14, 0, 0]),
        b(0.012, 0.1, 0.62, -0.455, 1.45, -20.5, STEEL, turn=[14, 0, 0]),
    ]
    # Rails that carry the ball up and out to the return.
    for x in (0.27, 0.4):
        parts.append(tube([(x, 0.08, -20.3), (x, 0.09, -20.62), (x, 0.2, -20.74), (x, 0.8, -20.76), (x, 1.15, -20.7), (x, 1.3, -20.5), (x, 1.32, -20.22)], 0.011, STEEL))
    # A box of switches.
    parts += [
        b(0.24, 0.32, 0.09, 0.68, 1.4, -20.86, CREAM, r=0.012),
        b(0.18, 0.05, 0.006, 0.68, 1.63, -20.908, CHARCOAL),
        tube([(0.68, 1.72, -20.84), (0.68, 1.85, -20.8), (0.8, 1.95, -20.6), (0.82, 2.0, -20.25)], 0.009, "#1a1a1a r0.6"),
    ]
    return parts


def ball_return():
    """It faces +Z. The hood is at the back, toward the pins."""
    parts = [
        hit(0.62, 1.05, 0.44, 0, 0, -0.53), hit(0.58, 0.6, 1.05, 0, 0, 0.2),
        # The hood: a rounded teal shell with an open mouth and a cream flash.
        b(0.6, 0.5, 0.42, 0, 0.05, -0.53, TEAL, r=0.05),
        b(0.6, 0.3, 0.42, 0, 0.8, -0.53, TEAL, r=0.09),
        b(0.09, 0.35, 0.4, 0.255, 0.5, -0.53, TEAL, r=0.03), b(0.09, 0.35, 0.4, -0.255, 0.5, -0.53, TEAL, r=0.03),
        b(0.44, 0.3, 0.02, 0, 0.53, -0.62, DARK), b(0.44, 0.012, 0.2, 0, 0.53, -0.45, DARK),
        b(0.612, 0.022, 0.43, 0, 0.782, -0.53, CREAM, r=0.01),
        b(0.612, 0.022, 0.43, 0, 0.51, -0.53, CREAM, r=0.01),
        b(0.24, 0.13, 0.03, 0, 0.9, -0.332, "chrome", r=0.012),
        b(0.21, 0.1, 0.006, 0, 0.915, -0.316, CHARCOAL),
        b(0.56, 0.05, 0.38, 0, 0, -0.53, CHARCOAL),
        # The rack: two rows of balls between three rails, over a long tray on tapered legs.
        b(0.6, 0.07, 1.02, 0, 0.44, 0.19, TANGERINE, r=0.03),
        b(0.55, 0.008, 0.97, 0, 0.508, 0.19, CHARCOAL, r=0.003),
    ]
    for x in (-0.262, -0.17, -0.074, 0.074, 0.17, 0.262):
        high = {0.262: 0.605, 0.17: 0.538, 0.074: 0.538}[abs(x)]
        parts.append(tube([(x, 0.5, -0.31), (x, high, -0.3), (x, high, 0.68), (x, 0.5, 0.69)], 0.011, "chrome"))
    parts.append(tube([(-0.262, 0.605, 0.68), (-0.262, 0.62, 0.7), (0.262, 0.62, 0.7), (0.262, 0.605, 0.68)], 0.011, "chrome"))
    for x in (-0.2, 0.2):
        parts.append(b(0.035, 0.44, 0.035, x, 0.0, 0.58, "bowling_walnut"))
        parts.append(b(0.04, 0.05, 0.04, x, 0.0, 0.58, BRASS))
    return prop(parts, script="bowling/ball_return", merge=True)


def ball_rack():
    parts = [hit(1.42, 1.15, 0.42, 0, 0, 0)]
    for x in (-0.7, 0.7):
        parts.append(prism([[-0.17, 0.08], [0.19, 0.08], [0.13, 1.16], [-0.17, 1.16]], 0.035, x, 0, 0, "bowling_walnut", turn=[0, 90, 0]))
        for z in (-0.12, 0.13):
            parts.append(cyl(0.032, 0.1, x, 0, z, BRASS))
    for shelf in range(3):
        y, z = 1.02 - shelf * 0.35, -0.02 + shelf * 0.035
        # Two rails hold each row, over a painted shelf.
        for side in (-0.066, 0.066):
            parts.append(tube([(-0.69, y - 0.096, z + side), (0.69, y - 0.096, z + side)], 0.011, "chrome"))
        parts.append(b(1.37, 0.018, 0.27, 0, y - 0.15, z, TEAL if shelf != 1 else TANGERINE))
        parts.append(b(1.37, 0.022, 0.014, 0, y - 0.152, z + 0.137, BRASS))
    parts.append(b(1.37, 0.95, 0.012, 0, 0.12, -0.165, CREAM))
    return prop(parts, script="bowling/ball_rack", merge=True)


def telescore():
    low, tall = 2.42, 0.52
    parts = [
        b(1.68, tall + 0.08, 0.045, 0, low - 0.04, 0, "bowling_walnut", r=0.02),
        b(1.64, 0.012, 0.02, 0, low - 0.014, 0.026, BRASS), b(1.64, 0.012, 0.02, 0, low + tall + 0.002, 0.026, BRASS),
        b(0.012, tall + 0.02, 0.02, 0.808, low - 0.01, 0.026, BRASS), b(0.012, tall + 0.02, 0.02, -0.808, low - 0.01, 0.026, BRASS),
        b(1.3, 0.05, 0.05, 0, low + tall / 2, -0.04, CHARCOAL),
    ]
    for x in (-0.72, 0.72):
        parts.append(b(0.04, 0.1, 0.05, x, low + tall - 0.02, -0.03, BRASS, r=0.01))
    return prop(parts, script="bowling/lane_telescore", merge=True)


def main():
    wprops("bowling_lanes", {
        "bowling_lane": lane(),
        "bowling_ball_return": ball_return(),
        "bowling_ball_rack": ball_rack(),
        "bowling_telescore": telescore(),
        "bowling_mirror_ball": prop([], script="bowling/lane_mirror_ball"),
    }, apart=True)


if __name__ == "__main__":
    main()
