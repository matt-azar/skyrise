#!/usr/bin/env python3
"""Makes the sounds of the Desert Comet's pit. Name some to make only those again."""
import sys

from synth import *


def knock(pitch, seconds=0.1, soft=2600):
    """A small hard cube on something."""
    return mix(seconds, (0, ring(pitch, WOOD, seconds, 0.03), 0.6), (0, decay(band(noise(seconds), 500, soft), 0.02), 0.7))


def casino_pit_dice_felt_0():
    return knock(520, 0.12, 1500)


def casino_pit_dice_felt_1():
    return knock(610, 0.11, 1800)


def casino_pit_dice_felt_2():
    return knock(455, 0.13, 1300)


def casino_pit_dice_wall():
    """On the rubber points of the end wall, with the table's hollow behind it."""
    return room(mix(0.25, (0, knock(300, 0.2, 1100), 1), (0.004, ring(95, WOOD, 0.24), 0.8)), 0.25, 0.2)


def casino_pit_dice_clack():
    return mix(0.09, (0, ring(2300, WOOD, 0.08, 0.02), 0.8), (0, decay(band(noise(0.05), 2500, 8000), 0.008), 0.5))


def casino_pit_dice_shake():
    clacks = [(0.02 + i * 0.075 + dice.uniform(-0.015, 0.015), ring(dice.uniform(1700, 2500), WOOD, 0.07, 0.03), dice.uniform(0.3, 0.8)) for i in range(7)]
    return mix(0.62, *clacks)


def casino_pit_dice_back():
    """The dice gathered back over the felt."""
    rub = band(noise(0.7), 400, 2200) * np.sin(np.pi * np.linspace(0, 1, int(0.7 * RATE))) ** 1.5
    return mix(0.8, (0, rub, 0.25), (0.1, casino_pit_dice_clack(), 0.3), (0.42, casino_pit_dice_clack(), 0.25), (0.66, casino_pit_dice_clack(), 0.4))


def casino_pit_puck():
    return mix(0.2, (0, ring(780, WOOD, 0.18), 0.8), (0.05, ring(860, WOOD, 0.1), 0.35), (0, decay(band(noise(0.1), 300, 1800), 0.02), 0.6))


def casino_pit_toggle():
    """A bat-handled switch and the relay behind it."""
    return mix(0.24, (0, ring(1500, METAL, 0.09), 0.5), (0, decay(band(noise(0.06), 1200, 6000), 0.01), 0.8), (0.07, ring(620, WOOD, 0.12), 0.6))


def casino_pit_cage():
    """Three dice in a wire birdcage as it turns over."""
    wires = [(0.05 + i * 0.09 + dice.uniform(-0.03, 0.03), ring(dice.uniform(1900, 3100), METAL, 0.2, 0.02), dice.uniform(0.1, 0.3)) for i in range(12)]
    taps = [(at + 0.004, ring(dice.uniform(900, 1500), WOOD, 0.07), loud * 2) for at, _, loud in wires]
    return room(mix(1.4, *wires, *taps), 0.4, 0.2)


def casino_pit_bell():
    """The small desk bell that tells the pit somebody has won."""
    return room(mix(1.0, (0, ring(2093, BELL, 0.9), 0.6), (0.11, ring(2093, BELL, 0.8), 0.5)), 0.6, 0.2)


for name, made in list(globals().items()):
    if name.startswith(("casino_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
