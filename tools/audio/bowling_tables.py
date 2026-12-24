#!/usr/bin/env python3
"""Makes the sounds of the billiard hall: pool, shuffleboard, darts and beads.

  tools/audio/bowling_tables.py          Make whatever is missing
  tools/audio/bowling_tables.py NAME     Make these again
"""
import sys

import numpy as np

from synth import *


def tick(seconds, low, high, fade):
    return decay(band(noise(seconds), low, high), fade, 0.0003)


def bowling_ball_click():
    # Phenolic balls: a few very short high tones on top of a tick.
    tone = ring(2650, [(1, 1, 0.022), (1.93, 0.8, 0.016), (2.87, 0.5, 0.011), (0.42, 0.35, 0.03)], 0.16)
    return room(mix(0.16, (0, tone, 0.8), (0, tick(0.02, 2500, 12000, 0.006), 0.6)), 0.25, 0.05)


def bowling_cue_strike():
    return room(mix(0.2, (0, ring(820, [(1, 1, 0.03), (2.2, 0.6, 0.02), (0.31, 0.8, 0.05)], 0.2), 0.8),
                    (0, tick(0.05, 400, 4200, 0.02), 0.8)), 0.25, 0.06)


def bowling_cushion():
    return room(mix(0.35, (0, decay(sine(slide(150, 82, 0.3, 0.5), 0.3), 0.12), 1.0),
                    (0, tick(0.12, 120, 900, 0.05), 0.8), (0.004, ring(210, WOOD, 0.2), 0.4)), 0.3, 0.08)


def bowling_pocket():
    # Over the lip, into the leather and against whatever is there.
    return room(mix(0.7, (0, tick(0.1, 90, 700, 0.06), 0.7), (0.07, decay(sine(slide(130, 70, 0.2), 0.2), 0.12), 1.0),
                    (0.075, tick(0.12, 200, 1500, 0.05), 0.6), (0.19, ring(260, WOOD, 0.2), 0.5), (0.3, ring(230, WOOD, 0.2), 0.25)), 0.3, 0.1)


def bowling_ball_return():
    seconds = 1.7
    t = times(seconds)
    # A hard ball rolling down a wooden gully over its joints.
    turning = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(np.linspace(6, 13, len(t))) / RATE)
    rumble = (band(noise(seconds), 140, 620) * 1.4 + band(noise(seconds), 900, 2400) * 0.25) * turning
    x = shape(rumble * np.linspace(0.5, 1.0, len(t)), 0.1, 0.12) * 0.8
    joints = [(j, ring(300 + 40 * i, WOOD, 0.12), 0.35) for i, j in enumerate((0.3, 0.68, 1.0, 1.28))]
    return room(mix(1.9, (0, x, 1), *joints, (1.66, ring(520, WOOD, 0.15), 0.7)), 0.3, 0.1)


def bowling_rack():
    hits = [(0.02 + 0.42 * dice.random() ** 1.4, ring(2300 + 700 * dice.random(), [(1, 1, 0.02), (1.9, 0.7, 0.014)], 0.1), 0.2 + 0.5 * dice.random()) for _ in range(26)]
    slide_on = shape(band(noise(0.5), 300, 2600), 0.05, 0.2) * 0.35
    return room(mix(1.0, (0, slide_on, 1), *hits, (0.62, ring(330, WOOD, 0.2), 0.8)), 0.3, 0.1)


def bowling_chalk():
    # Dry squeaks as the cube turns on the tip.
    parts = []
    for i, start in enumerate((0.0, 0.24, 0.47, 0.74)):
        long = 0.13 + 0.05 * dice.random()
        squeak = sine(slide(1500 + 220 * i % 500, 2100, long) + 60 * band(noise(long), high=60) * 8, long)
        grit = band(noise(long), 1500, 6500)
        parts.append((start, shape(squeak * 0.22 + grit * (0.6 + 0.4 * np.sign(sine(70, long))), 0.02, 0.04), 0.9))
    return mix(1.0, *parts)


def bowling_chalkboard():
    parts, at = [], 0.0
    for i in range(6):
        long = dice.uniform(0.05, 0.13)
        stroke = band(noise(long), 1800, 8500) * (0.7 + 0.3 * sine(110, long))
        parts += [(at, tick(0.02, 700, 5000, 0.006), 0.7), (at, shape(stroke, 0.006, 0.03), 0.45)]
        at += long + dice.uniform(0.03, 0.07)
    return room(mix(1.1, *parts), 0.2, 0.06)


def bowling_dart():
    # A point going into sisal, and a small twang from the shaft.
    twang = decay(sine(slide(330, 300, 0.25), 0.25), 0.12) * (1 + 0.5 * sine(38, 0.25))
    return room(mix(0.35, (0, tick(0.08, 160, 1800, 0.03), 1.0), (0, decay(sine(slide(190, 110, 0.1), 0.1), 0.05), 0.8), (0.004, twang, 0.12)), 0.25, 0.06)


def bowling_dart_pull():
    return mix(0.25, (0, shape(band(noise(0.1), 700, 3800), 0.05, 0.03), 0.8), (0.095, tick(0.05, 500, 3000, 0.02), 0.9))


def bowling_puck_hit():
    return room(mix(0.3, (0, ring(1750, [(1, 1, 0.07), (1.62, 0.7, 0.05), (2.71, 0.5, 0.03), (4.1, 0.3, 0.02)], 0.25), 0.7),
                    (0, tick(0.03, 900, 7000, 0.01), 0.7)), 0.25, 0.07)


def bowling_puck_fall():
    return room(mix(0.5, (0, ring(330, WOOD, 0.2), 1.0), (0, tick(0.06, 200, 2200, 0.03), 0.7), (0.09, ring(1300, METAL, 0.15), 0.18), (0.16, ring(300, WOOD, 0.2), 0.4)), 0.3, 0.1)


def loop_bowling_puck():
    # Steel over wax beads.
    grains = band((dice.random(int(2.6 * RATE)) > 0.985) * dice.uniform(0.3, 1, int(2.6 * RATE)), 2200, 9000)
    return seamless(band(noise(2.6), 900, 4200) * 0.35 + grains * 1.2 + band(noise(2.6), 150, 500) * 0.3, 0.4)


def bowling_bead():
    return room(mix(0.4, (0, shape(band(noise(0.16), 2500, 8000), 0.03, 0.03), 0.18), (0.15, ring(1150, WOOD, 0.15), 1.0), (0.158, ring(1420, WOOD, 0.15), 0.6)), 0.25, 0.08)


def bowling_cue_wood():
    return room(mix(0.4, (0, ring(410, WOOD, 0.2), 1.0), (0, tick(0.04, 200, 2500, 0.02), 0.5), (0.11, ring(520, WOOD, 0.15), 0.35)), 0.25, 0.08)


def bowling_pull_chain():
    beads = [(i * 0.012, tick(0.02, 3000, 9000, 0.004), 0.25) for i in range(7)]
    return mix(0.3, *beads, (0.1, ring(1900, METAL, 0.08), 0.5), (0.1, tick(0.03, 700, 5000, 0.008), 0.9))


def main():
    wanted = sys.argv[1:]
    here = [name for name in globals() if name.startswith(("bowling_", "loop_bowling_"))]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), 0.45 if name.startswith("loop_") else 0.7, 1)
            print("made", name)


if __name__ == "__main__":
    main()
