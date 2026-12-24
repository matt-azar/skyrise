#!/usr/bin/env python3
"""Makes the sounds of level 8's concourse, workshop and office.

  tools/audio/bowling_concourse.py                 Make whatever is missing
  tools/audio/bowling_concourse.py bowling_bell    Make these again
"""
import sys

from synth import *


def _thud(low=90, seconds=0.16, bright=700):
    return mix(seconds + 0.05, (0, decay(band(noise(seconds), 60, bright), seconds * 0.6), 1), (0, decay(sine(slide(low * 1.6, low, seconds), seconds), seconds), 0.9))


def _tick(low=1200, high=6000, fade=0.012):
    return decay(band(noise(0.06), low, high), fade, 0.0005)


# Shoe counter

def bowling_bell():
    return room(mix(1.8, (0, ring(2350, BELL, 1.7), 1), (0, _tick(2000, 8000), 0.6)), 0.5, 0.15)


def bowling_register():
    keys = [(i * 0.07, _tick(700, 3500, 0.02), 0.7) for i in range(3)]
    return mix(1.7, *keys, (0.27, _thud(140, 0.1, 1800), 0.8), (0.3, ring(1870, BELL, 1.3), 0.7), (0.34, shape(band(noise(0.35), 300, 2400), 0.02, 0.15), 0.35), (0.7, _thud(80), 0.9))


def bowling_drawer():
    return mix(0.7, (0, shape(band(noise(0.4), 200, 1800) * (0.7 + 0.3 * sine(31, 0.4)), 0.05, 0.1), 0.45), (0.38, _thud(100, 0.12, 1200), 1))


def bowling_spray():
    return shape(band(noise(0.55), 2600, 12000) * slide(1.0, 0.75, 0.55), 0.012, 0.09)


def bowling_shoes():
    return mix(0.8, (0.0, _thud(150, 0.08, 1500), 0.8), (0.13, _thud(135, 0.08, 1300), 1), (0.35, shape(band(noise(0.22), 900, 5000), 0.05, 0.12), 0.25))


def bowling_sole():
    return mix(0.14, (0, _tick(500, 2600, 0.02), 1), (0.035, shape(band(noise(0.09), 1800, 6000), 0.02, 0.06), 0.35))


def bowling_chair():
    """One chair, moved a little, in another room."""
    x = band(noise(0.9), 120, 900) * (0.4 + 0.6 * np.abs(sine(slide(46, 61, 0.9), 0.9)))
    return band(room(mix(1.5, (0, shape(x, 0.1, 0.12), 1), (1.05, _thud(75, 0.12, 500), 0.8)), 1.4, 0.6, 900), high=1100)


def bowling_switch():
    return mix(0.25, (0, _tick(500, 3800, 0.02), 1), (0.03, ring(260, WOOD, 0.2), 0.7), (0.035, _tick(1500, 7000, 0.008), 0.5))


def bowling_chime():
    """Two notes that ask for attention."""
    return room(mix(1.9, (0, vibes(76, 0.7, 0.8), 0.8), (0.42, vibes(72, 0.9, 0.8), 0.8)), 0.9, 0.3, 3000)


def bowling_paper():
    return shape(band(noise(0.28), 1800, 9000) * (0.4 + 0.6 * np.abs(band(noise(0.28), high=30) * 9).clip(0, 1)), 0.03, 0.12)


# Lockers and cases

def bowling_locker_open():
    return mix(0.8, (0, _tick(900, 5000, 0.015), 0.9), (0.02, ring(410, METAL, 0.35), 0.5), (0.12, shape(sine(slide(520, 690, 0.35, 0.6), 0.35) * (0.5 + 0.5 * band(noise(0.35), high=60) * 5), 0.08, 0.15), 0.12))


def bowling_locker_close():
    return room(mix(0.8, (0, _thud(120, 0.12, 2200), 1), (0.0, ring(233, METAL, 0.6), 0.75), (0.03, ring(317, METAL, 0.4), 0.4)), 0.4, 0.15)


def bowling_locked():
    return mix(0.5, *[(t, ring(480 + 30 * i, METAL, 0.12), 0.5) for i, t in enumerate((0, 0.09, 0.17))], *[(t, _tick(800, 4000, 0.015), 0.8) for t in (0, 0.09, 0.17)])


def bowling_key():
    return mix(0.7, (0, ring(3100, METAL, 0.2), 0.4), (0.09, _tick(1500, 7000, 0.01), 0.7), (0.3, _tick(700, 3000, 0.02), 1), (0.31, ring(640, METAL, 0.2), 0.4))


def bowling_glass_door():
    return mix(0.6, (0, ring(980, GLASS, 0.3), 0.35), (0, _tick(700, 3000, 0.02), 0.8), (0.06, shape(band(noise(0.3), 200, 900), 0.1, 0.15), 0.25))


def bowling_cards():
    return mix(1.3, *[(i * 0.105 + dice.uniform(0, 0.03), _tick(900, 5200, 0.018), 0.5 + 0.5 * dice.random()) for i in range(11)])


# Penny scale and popcorn

def bowling_scale_spring():
    wobble = sine(slide(210, 165, 1.4), 1.4) * np.abs(sine(5.2, 1.4))
    return mix(1.6, (0, _thud(70, 0.2, 500), 1), (0.05, decay(wobble, 1.2), 0.22), (0.05, decay(sine(1380, 1.3), 1.0), 0.05))


def bowling_card_drop():
    return mix(1.1, (0, ring(2700, GLASS, 0.15), 0.3), (0.1, _tick(700, 3000, 0.02), 0.8), (0.22, ring(300, METAL, 0.25), 0.4), (0.42, bowling_paper(), 0.4), (0.68, _tick(1200, 5000, 0.015), 0.7))


def loop_bowling_kettle():
    return seamless(band(noise(3.5), 120, 900) * 0.6 + band(noise(3.5), 3000, 9000) * (0.25 + 0.8 * np.abs(band(noise(3.5), high=12))), 0.5)


def bowling_pop():
    return mix(0.2, (0, decay(band(noise(0.1), 500, 5000), 0.022, 0.0004), 1), (0, decay(sine(slide(520, 260, 0.06), 0.06), 0.04), 0.6), (0.06, ring(1500, METAL, 0.1), 0.15))


def bowling_crunch():
    return mix(0.6, *[(i * 0.05 + dice.random() * 0.03, decay(band(noise(0.08), 1400, 7500), 0.03), 0.4 + dice.random() * 0.6) for i in range(9)])


def bowling_scoop():
    return mix(0.7, *[(0.02 + 0.45 * dice.random(), decay(band(noise(0.05), 800, 6000), 0.02), 0.3 + 0.7 * dice.random()) for _ in range(34)])


# Workshop

def loop_bowling_drill():
    t = times(2.0)
    motor = sum(np.sin(2 * np.pi * f * t + p) * a for f, a, p in ((60, 0.8, 0), (120, 0.6, 1), (240, 0.3, 2), (485, 0.25, 0), (970, 0.12, 1)))
    return motor * 0.5 + seamless(band(noise(2.5), 700, 3500), 0.5) * 0.25


def loop_bowling_drill_bite():
    x = band(noise(2.4), 500, 5200) * (0.55 + 0.45 * sine(38, 2.4)) + band(np.sign(sine(212, 2.4)), 200, 2600) * 0.3
    return seamless(x, 0.4)


def loop_bowling_sand():
    return seamless(band(noise(1.9), 1500, 8000) * (0.15 + 0.85 * np.abs(sine(2.0, 1.9)) ** 0.7), 0.4)


def bowling_brush():
    return shape(band(noise(0.45), 900, 4200) * np.sin(np.linspace(0, np.pi, int(0.45 * RATE))), 0.08, 0.15)


def bowling_punch():
    """The time clock: a spring, a hammer and a small bell."""
    return room(mix(1.2, (0, _tick(600, 2600, 0.02), 0.5), (0.06, shape(band(noise(0.08), 300, 1500), 0.02, 0.03), 0.3), (0.16, _thud(85, 0.16, 2400), 1.1),
                    (0.165, ring(205, METAL, 0.4), 0.6), (0.18, ring(1980, BELL, 0.8), 0.18)), 0.4, 0.15)


def bowling_tool():
    return mix(0.6, (0, ring(1250, METAL, 0.45), 0.6), (0.0, _tick(900, 5000, 0.015), 0.8), (0.08, ring(210, WOOD, 0.15), 0.7))


def bowling_wood():
    return mix(0.35, (0, ring(610, WOOD, 0.3), 1), (0, _tick(500, 3000, 0.02), 0.6))


# Office

def bowling_adding_key():
    return mix(0.16, (0, _tick(500, 3000, 0.016), 1), (0.035, _tick(1200, 5000, 0.01), 0.6))


def bowling_adding_total():
    grind = [(0.03 + i * 0.045, _tick(400, 2600, 0.018), 0.7) for i in range(9)]
    return mix(0.9, *grind, (0, shape(band(noise(0.45), 150, 900), 0.05, 0.1), 0.35), (0.48, _thud(130, 0.1, 2000), 1), (0.55, bowling_paper(), 0.35))


def bowling_dial_click():
    return _tick(2200, 9000, 0.006)


def bowling_dial_gate():
    """One tick that lands a little deeper than the rest."""
    return mix(0.16, (0, _tick(500, 2600, 0.016), 1), (0.004, ring(300, WOOD, 0.14), 0.7))


def bowling_safe_open():
    return room(mix(1.9, (0, ring(155, METAL, 0.5), 0.6), (0, _thud(60, 0.2, 900), 1), (0.25, _thud(75, 0.2, 700), 0.8), (0.55, shape(sine(slide(88, 112, 1.0), 1.0) * (0.6 + 0.4 * band(noise(1.0), high=25) * 8), 0.3, 0.4), 0.14)), 0.5, 0.2)


def bowling_lamp_chain():
    return mix(0.3, *[(i * 0.012, _tick(2500, 9000, 0.005), 0.25) for i in range(7)], (0.1, _tick(700, 3500, 0.015), 1))


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if not name.startswith(("bowling_", "loop_")) or getattr(made, "__module__", "") != "__main__":
            continue
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)


main()
